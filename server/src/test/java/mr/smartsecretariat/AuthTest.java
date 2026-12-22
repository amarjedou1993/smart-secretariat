package mr.smartsecretariat;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.stream.IntStream;
import org.junit.jupiter.api.Test;

class AuthTest extends ApiTest {
  private Reply login(String email, String password, String... headers) {
    return send("POST", "/api/auth/login", Map.of("email", email, "password", password), headers);
  }

  private String cookie(Reply r, String name) {
    return r.raw().headers().allValues("set-cookie").stream()
        .filter(c -> c.startsWith(name + "="))
        .findFirst()
        .orElseThrow(() -> new AssertionError("no cookie " + name + " in " + r.raw().headers()));
  }

  private static String value(String cookie) {
    return cookie.substring(cookie.indexOf('=') + 1, cookie.indexOf(';'));
  }

  @Test
  void browserSessionLivesInACookieScriptsCannotRead() {
    var first = send("GET", "/api/auth/me", null);
    first.refused(401, "signed-out");
    var csrf = value(cookie(first, "XSRF-TOKEN"));

    login(DESK, "demo1234").refused(403, "csrf");
    var in =
        login(DESK, "demo1234", "Cookie", "XSRF-TOKEN=" + csrf, "X-XSRF-TOKEN", csrf).ok();
    assertThat(in.text("role")).isEqualTo("secretariat");
    var session = cookie(in, "session");
    assertThat(session).contains("HttpOnly", "SameSite=Strict", "Path=/");
    assertThat(in.body().toString()).doesNotContain(value(session));

    var cookies = "session=" + value(session) + "; XSRF-TOKEN=" + csrf;
    send("GET", "/api/auth/me", null, "Cookie", cookies).ok();
    // Another site can make the browser send the cookies, not the header.
    send("PUT", "/api/directorates/x", Map.of("nameFr", "X", "nameAr", "X"), "Cookie", cookies)
        .refused(403, "csrf");
    // A made-up bearer header must not switch the check off and use the cookie.
    send(
            "PUT", "/api/directorates/x", Map.of("nameFr", "X", "nameAr", "X"),
            "Cookie", cookies, "Authorization", "Bearer x")
        .refused(401, "signed-out");
    send(
            "PUT", "/api/directorates/x", Map.of("nameFr", "X", "nameAr", "X"),
            "Cookie", cookies, "X-XSRF-TOKEN", csrf)
        .ok();

    var out = send("POST", "/api/auth/logout", Map.of(), "Cookie", cookies, "X-XSRF-TOKEN", csrf).ok();
    assertThat(cookie(out, "session")).contains("Max-Age=0");
    send("GET", "/api/auth/me", null, "Cookie", cookies).refused(401, "signed-out");
  }

  @Test
  void wrongPasswordAndUnknownAccountLookTheSame() {
    var body = Map.of("email", DESK, "password", "wrong-password");
    send("POST", "/api/auth/token", body).refused(401, "wrong-credentials");
    send("POST", "/api/auth/token", Map.of("email", "nobody@demo.mr", "password", "x"))
        .refused(401, "wrong-credentials");
  }

  @Test
  void guessingIsStoppedEvenWithSimultaneousTries() {
    var body = Map.of("email", DESK, "password", "wrong-password");
    var codes =
        IntStream.range(0, 12)
            .mapToObj(
                i -> CompletableFuture.supplyAsync(() -> send("POST", "/api/auth/token", body)))
            .toList()
            .stream()
            .map(CompletableFuture::join)
            .map(Reply::status)
            .toList();
    assertThat(codes.stream().filter(c -> c == 401)).hasSize(5);
    assertThat(codes.stream().filter(c -> c == 429)).hasSize(7);
    // The right password waits too.
    send("POST", "/api/auth/token", Map.of("email", DESK, "password", "demo1234"))
        .refused(429, "locked");
  }

  @Test
  void oneAddressCannotTryManyAccounts() {
    for (var i = 0; i < 20; i++) {
      send("POST", "/api/auth/token", Map.of("email", "a" + i + "@demo.mr", "password", "x"))
          .refused(401, "wrong-credentials");
    }
    send("POST", "/api/auth/token", Map.of("email", DESK, "password", "demo1234"))
        .refused(429, "locked");
  }

  private Reply newTablet() {
    return as(ADMIN)
        .post(
            "/api/accounts/device",
            Map.of("personId", "p-heritage", "role", "director", "pin", "4827"))
        .ok();
  }

  private String enrol(String code) {
    return send("POST", "/api/auth/device/enrol", Map.of("code", code, "name", "Tablette"))
        .ok()
        .text("deviceToken");
  }

  private Reply pin(String device, String pin) {
    return send("POST", "/api/auth/device/sign-in", Map.of("deviceToken", device, "pin", pin));
  }

  @Test
  void tabletIsAssignedOnceThenOpensWithItsPin() {
    var account = newTablet();
    var code = account.text("enrolmentCode");
    var device = enrol(code);
    send("POST", "/api/auth/device/enrol", Map.of("code", code)).refused(401, "wrong-code");

    pin(device, "0000").refused(401, "wrong-pin");
    var in = pin(device, "4827").ok();
    var app = new App(in.text("token"));
    assertThat(app.get("/api/auth/me").ok().text("personId")).isEqualTo("p-heritage");
    app.post("/api/devices/heartbeat", Map.of("version", "1.2", "platform", "android", "locale", "ar")).ok();

    // Lost tablet: the super-admin removes it, everything stops at once.
    var admin = as(ADMIN);
    var row = admin.get("/api/devices").ok().body().get(0);
    assertThat(row.path("version").asString()).isEqualTo("1.2");
    admin.delete("/api/devices/" + row.path("id").asString()).ok();
    app.get("/api/auth/me").refused(401, "signed-out");
    pin(device, "4827").refused(401, "wrong-code");
  }

  @Test
  void tooManyWrongPinsUnassignTheTablet() {
    var uid = newTablet().text("uid");
    var device = enrol(as(ADMIN).post("/api/accounts/" + uid + "/enrolment-code").text("enrolmentCode"));
    for (var i = 0; i < 14; i++) {
      pin(device, "0000").refused(401, "wrong-pin");
      if (i >= 4) pin(device, "4827").refused(429, "locked");
      db.sql("update accounts set locked_until = null where id = ?", uid).update();
    }
    pin(device, "0000").refused(401, "wrong-code");
    pin(device, "4827").refused(401, "wrong-code");
  }

  @Test
  void codeExpiresAndWeakPinsAreRefused() {
    var code = newTablet().text("enrolmentCode");
    db.sql("update enrolment_codes set expires_at = now() - interval '1 second'").update();
    send("POST", "/api/auth/device/enrol", Map.of("code", code)).refused(401, "wrong-code");
    for (var weak : new String[] {"1234", "1111", "9876", "12", "abcd"}) {
      as(ADMIN)
          .post(
              "/api/accounts/device",
              Map.of("personId", "p-heritage", "role", "director", "pin", weak))
          .refused(400, "weak-pin");
    }
  }

  @Test
  void sessionsEnd() {
    var idle = as(DESK);
    db.sql("update sessions set last_seen = now() - interval '5 hours'").update();
    idle.get("/api/auth/me").refused(401, "signed-out");

    var old = as(DESK);
    db.sql("update sessions set expires_at = now() - interval '1 second'").update();
    old.get("/api/auth/me").refused(401, "signed-out");
  }

  @Test
  void changingOnesPasswordEndsTheOtherSessions() {
    var here = as(DESK);
    var elsewhere = as(DESK);
    here.post("/api/auth/secret", Map.of("current", "nope", "next", "a much better one"))
        .refused(400, "wrong-credentials");
    here.post("/api/auth/secret", Map.of("current", "demo1234", "next", "short"))
        .refused(400, "weak-password");
    here.post("/api/auth/secret", Map.of("current", "demo1234", "next", "a much better one")).ok();
    here.get("/api/auth/me").ok();
    elsewhere.get("/api/auth/me").refused(401, "signed-out");
    send("POST", "/api/auth/token", Map.of("email", DESK, "password", "demo1234"))
        .refused(401, "wrong-credentials");
  }

  @Test
  void rolesAndAccessChangeAtOnce() {
    var admin = as(ADMIN);
    var uid = as(DESK).get("/api/auth/me").text("uid");
    var desk = as(DESK);
    admin.put("/api/accounts/" + uid + "/role", Map.of("role", "reception")).ok();
    desk.get("/api/auth/me").refused(401, "signed-out");
    var reception = as(DESK);
    reception.get("/api/folders?hostId=minister").refused(403, "not-authorized");
    admin.delete("/api/accounts/" + uid).ok();
    reception.get("/api/auth/me").refused(401, "signed-out");

    var me = admin.get("/api/auth/me").text("uid");
    admin.delete("/api/accounts/" + me).refused(409, "last-super-admin");
    admin.put("/api/accounts/" + me + "/role", Map.of("role", "reception"))
        .refused(409, "last-super-admin");
  }

  @Test
  void archivingSomeoneClosesTheirAccess() {
    var director = as(HERITAGE);
    var desk = as(DESK);
    desk.put("/api/people/p-heritage/active", Map.of("active", false)).ok();
    director.get("/api/auth/me").refused(401, "signed-out");
    send("POST", "/api/auth/token", Map.of("email", HERITAGE, "password", "demo1234"))
        .refused(401, "not-authorized");
    desk.put("/api/people/minister/active", Map.of("active", false)).refused(403, "not-authorized");
    desk.put("/api/people/p-sg/active", Map.of("active", false)).refused(403, "not-authorized");
  }

  @Test
  void nothingSecretIsStoredInClear() {
    var device = enrol(newTablet().text("enrolmentCode"));
    var token = pin(device, "4827").ok().text("token");
    var stored =
        db.sql(
                "select string_agg(t, ' ') from (select a::text t from accounts a"
                    + " union all select s::text from sessions s union all select d::text from devices d) x")
            .query(String.class)
            .single();
    assertThat(stored).contains("$argon2id$").doesNotContain(device, token, "4827:", "demo1234");
  }
}
