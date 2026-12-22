package mr.smartsecretariat;

import static org.assertj.core.api.Assertions.assertThat;

import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.web.servlet.mvc.method.annotation.RequestMappingHandlerMapping;

class PermissionsTest extends ApiTest {
  @Autowired
  @Qualifier("requestMappingHandlerMapping")
  RequestMappingHandlerMapping mapping;

  private static final Set<String> PUBLIC =
      Set.of(
          "POST /api/auth/login",
          "POST /api/auth/token",
          "POST /api/auth/device/enrol",
          "POST /api/auth/device/sign-in");

  private static final Set<String> WALL_MAY =
      Set.of(
          "GET /api/auth/me",
          "POST /api/auth/logout",
          "POST /api/auth/secret",
          "GET /api/wall",
          "GET /api/settings",
          "GET /api/files/{id}",
          "POST /api/devices/heartbeat");

  /** Every address of the server: a new one is covered the day it is added. */
  private List<String> endpoints() {
    var out = new ArrayList<String>();
    mapping
        .getHandlerMethods()
        .forEach(
            (info, handler) -> {
              if (!handler.getBeanType().getName().startsWith("mr.smartsecretariat")) return;
              for (var path : info.getPatternValues()) {
                for (var m : info.getMethodsCondition().getMethods()) out.add(m + " " + path);
              }
            });
    assertThat(out).hasSizeGreaterThan(70);
    return out;
  }

  private static String fill(String path) {
    return path.replaceAll("\\{[^/]*\\{[^}]*}}", "x").replaceAll("\\{[^}]*}", "x").replaceAll("}", "");
  }

  @Test
  void nothingAnswersWithoutSigningIn() {
    for (var e : endpoints()) {
      if (PUBLIC.contains(e)) continue;
      var part = e.split(" ");
      send(part[0], fill(part[1]), part[0].equals("GET") ? null : Map.of(), "Authorization", "Bearer x")
          .refused(401, "signed-out");
    }
  }

  @Test
  void theLobbyScreenReachesOnlyItsBoard() {
    var wall = as(WALL);
    for (var e : endpoints()) {
      if (PUBLIC.contains(e) || WALL_MAY.contains(e)) continue;
      var part = e.split(" ");
      var r = send(part[0], fill(part[1]), part[0].equals("GET") ? null : Map.of(), "Authorization", "Bearer " + wall.token);
      assertThat(r.status()).as(e).isEqualTo(403);
    }
    wall.get("/api/wall").ok();
  }

  @Test
  void otherAddressesAreClosed() {
    var admin = as(ADMIN);
    assertThat(admin.get("/actuator/env").status()).isEqualTo(403);
    assertThat(admin.get("/anything").status()).isEqualTo(403);
    assertThat(send("GET", "/actuator/health", null).ok().text("status")).isEqualTo("UP");
  }

  @Test
  void oversizedRequestsAreRefusedUnread() {
    var r = send("POST", "/api/auth/token", Map.of("email", "x".repeat(600_000), "password", "x"));
    assertThat(r.status()).isEqualTo(413);
  }

  @Test
  void eachOfficeKeepsToItself() {
    var minister = as(DESK);
    var sg = as(SG_DESK);
    var a = minister.post("/api/appointments", appointment("minister", "Secret", tomorrowAt(9))).ok();
    var range = "&from=" + now.startOfToday() + "&to=" + tomorrowAt(23);
    for (var other : List.of(as(SG), sg)) {
      for (var list :
          List.of(
              "/api/appointments?hostId=minister" + range,
              "/api/visits?hostId=minister" + range,
              "/api/summons?hostId=minister" + range,
              "/api/audiences?hostId=minister",
              "/api/instructions?hostId=minister",
              "/api/folders?hostId=minister",
              "/api/meetings?hostId=minister")) {
        other.get(list).refused(403, "not-authorized");
      }
      other.post("/api/appointments/" + a.text("id") + "/cancel").refused(404, "not-found");
      other.post("/api/appointments", appointment("minister", "X", tomorrowAt(9)))
          .refused(403, "not-authorized");
    }
    minister.get("/api/appointments?hostId=sg" + range).refused(403, "not-authorized");
  }

  @Test
  void staffSeeOnlyWhatConcernsThem() {
    var director = as(HERITAGE);
    for (var list :
        List.of(
            "/api/appointments?hostId=minister" + today(),
            "/api/visits?hostId=minister" + today(),
            "/api/summons?hostId=minister" + today(),
            "/api/audiences?hostId=minister",
            "/api/instructions?hostId=minister",
            "/api/folders?hostId=minister",
            "/api/meetings?hostId=minister",
            "/api/notices",
            "/api/wall",
            "/api/photo-requests",
            "/api/people?includeInactive=true",
            "/api/accounts",
            "/api/devices",
            "/api/audit")) {
      director.get(list).refused(403, "not-authorized");
    }

    var desk = as(DESK);
    desk.post(
            "/api/instructions",
            Map.of("hostId", "minister", "toPersonIds", List.of("p-heritage"), "title", "Rapport", "priority", "high"))
        .ok();
    var mine = director.get("/api/instructions/mine").ok().body();
    assertThat(mine).hasSize(1);
    var id = mine.get(0).path("id").asString();
    var arts = as(ARTS);
    assertThat(arts.get("/api/instructions/mine").ok().body()).isEmpty();
    arts.post("/api/instructions/" + id + "/report", Map.of("status", "done")).refused(404, "not-found");
    director.post("/api/instructions/" + id + "/validate").refused(404, "not-found");
    director.post("/api/instructions/" + id + "/report", Map.of("status", "validated"))
        .refused(400, "invalid");
  }

  @Test
  void receptionReceivesButDoesNotDecide() {
    var reception = as(RECEPTION);
    var v = reception.post("/api/visits", visitor("minister", "Visiteur", "citizen")).ok();
    reception.post("/api/visits/" + v.text("id") + "/place", Map.of()).refused(403, "not-authorized");
    reception.get("/api/folders?hostId=minister").refused(403, "not-authorized");
    reception.post("/api/appointments", appointment("minister", "X", tomorrowAt(9)))
        .refused(403, "not-authorized");
    // Only today's agenda, whatever range is asked.
    as(DESK).post("/api/appointments", appointment("minister", "Demain", tomorrowAt(9))).ok();
    var seen =
        reception
            .get("/api/appointments?hostId=minister&from=" + now.startOfToday() + "&to=" + tomorrowAt(23))
            .ok()
            .body();
    assertThat(seen).hasSize(4);
    // Nor the Minister's words to the secretary.
    as(MINISTER).post("/api/notices/delegate", Map.of("title", "T", "link", "/folders", "note", "secret")).ok();
    assertThat(as(DESK).get("/api/notices").ok().body()).hasSize(1);
    assertThat(reception.get("/api/notices").ok().body()).isEmpty();
  }

  @Test
  void onlyTheHeadDecidesHisAvailability() {
    as(DESK).put("/api/presence/offices/minister", Map.of("available", false)).refused(403, "not-authorized");
    as(SG).put("/api/presence/offices/minister", Map.of("available", false)).refused(403, "not-authorized");
    as(MINISTER).put("/api/presence/offices/minister", Map.of("available", false)).ok();
    var offices = as(HERITAGE).get("/api/presence").ok().body().path("offices");
    assertThat(offices.path("minister").asBoolean()).isFalse();
    assertThat(offices.path("sg").asBoolean()).isTrue();
  }

  private String upload(App app, String kind, String host, byte[] bytes, int expected) {
    var head =
        "--b\r\nContent-Disposition: form-data; name=\"file\"; filename=\"p.png\"\r\nContent-Type: image/png\r\n\r\n";
    var out = new ByteArrayOutputStream();
    out.writeBytes(head.getBytes());
    out.writeBytes(bytes);
    out.writeBytes("\r\n--b--\r\n".getBytes());
    var r =
        send(
            "POST",
            "/api/files?kind=" + kind + (host == null ? "" : "&hostId=" + host),
            out.toByteArray(),
            "Content-Type", "multipart/form-data; boundary=b", "Authorization", "Bearer " + app.token);
    assertThat(r.status()).as(() -> r.body().toString()).isEqualTo(expected);
    return r.text("url");
  }

  @Test
  void picturesAreCleanedAndProtected() throws Exception {
    var png = new ByteArrayOutputStream();
    ImageIO.write(new BufferedImage(2000, 1000, BufferedImage.TYPE_INT_ARGB), "png", png);
    png.writeBytes("<script>hidden</script>".getBytes());
    var desk = as(DESK);
    upload(desk, "portrait", null, "<svg onload='x'/>".getBytes(), 400);
    upload(as(SG_DESK), "folder", "minister", png.toByteArray(), 403);

    var url = upload(desk, "folder", "minister", png.toByteArray(), 200);
    var form = folder("minister", "heritage");
    form.put("photo", url);
    desk.post("/api/folders", form).ok();

    var r = desk.get(url).ok().raw();
    assertThat(r.headers().firstValue("content-type")).hasValue("image/jpeg");
    assertThat(r.headers().firstValue("x-content-type-options")).hasValue("nosniff");
    assertThat(new String(r.body())).doesNotContain("hidden");
    assertThat(ImageIO.read(new java.io.ByteArrayInputStream(r.body())).getWidth()).isEqualTo(1600);
    as(HERITAGE).get(url).ok();
    as(ARTS).get(url).refused(404, "not-found");
    as(RECEPTION).get(url).refused(404, "not-found");
    as(WALL).get(url).refused(404, "not-found");

    form.put("photo", "https://elsewhere.example/p.jpg");
    desk.post("/api/folders", form).refused(400, "wrong-photo");
  }

  @Test
  void theAuditLogCannotBeRewritten() {
    as(DESK).post("/api/appointments", appointment("minister", "Tracé", tomorrowAt(9))).ok();
    var line = as(ADMIN).get("/api/audit?limit=1").ok().body().get(0);
    assertThat(line.path("action").asString()).isEqualTo("appointmentSaved");
    assertThat(line.path("actorName").asString()).isEqualTo("Secrétariat du Ministre");
    for (var sql : List.of("update audit set target = 'x'", "delete from audit", "truncate audit")) {
      org.assertj.core.api.Assertions.assertThatThrownBy(() -> db.sql(sql).update())
          .hasMessageContaining("audit log cannot be changed");
    }
  }
}
