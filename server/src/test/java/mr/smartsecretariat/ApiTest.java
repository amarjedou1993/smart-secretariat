package mr.smartsecretariat;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.net.http.WebSocket;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.CompletionStage;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.ApplicationContext;
import org.springframework.test.context.ActiveProfiles;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Talks to the running server over HTTP exactly as an app would, on a real
 * PostgreSQL holding the demo ministry, emptied before each test.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles({"demo", "test"})
abstract class ApiTest {
  static final String ADMIN = "admin@demo.mr";
  static final String MINISTER = "ministre@demo.mr";
  static final String DESK = "secretariat@demo.mr";
  static final String SG = "sg@demo.mr";
  static final String SG_DESK = "secretariat.sg@demo.mr";
  static final String HERITAGE = "directeur@demo.mr";
  static final String ARTS = "directeur.arts@demo.mr";
  static final String CABINET = "cabinet@demo.mr";
  static final String PROTOCOL = "protocole@demo.mr";
  static final String WRITER = "discours@demo.mr";
  static final String RECEPTION = "accueil@demo.mr";
  static final String WALL = "ecran@demo.mr";

  @LocalServerPort int port;
  @Autowired Db db;
  @Autowired Now now;
  @Autowired JsonMapper json;
  @Autowired ApplicationContext context;
  @Autowired mr.smartsecretariat.security.Throttle throttle;

  final HttpClient http = HttpClient.newHttpClient();

  @BeforeEach
  void freshMinistry() throws Exception {
    db.sql(
            """
            truncate files, photo_requests, people, directorates, organs, accounts, enrolment_codes,
              devices, sessions, appointments, visits, notices, summons, presence, audiences,
              instructions, folders, meetings, calls, call_candidates, settings, grants, speeches,
              folder_steps, reminders_sent, preferences, cleared, layouts cascade
            """)
        .update();
    var counts = throttle.getClass().getDeclaredField("counts");
    counts.setAccessible(true);
    ((Map<?, ?>) counts.get(throttle)).clear();
    context.getBean("demoData", ApplicationRunner.class).run(null);
  }

  record Reply(int status, JsonNode body, HttpResponse<byte[]> raw) {
    String code() {
      return body.path("code").asString();
    }

    String text(String field) {
      return body.path(field).asString();
    }

    Reply ok() {
      assertThat(status).as(() -> String.valueOf(body)).isBetween(200, 299);
      return this;
    }

    void refused(int expected, String code) {
      assertThat(status).as(() -> String.valueOf(body)).isEqualTo(expected);
      assertThat(code()).isEqualTo(code);
    }
  }

  /** An app signed in as someone, with a bearer token. */
  class App {
    final String token;

    App(String token) {
      this.token = token;
    }

    Reply get(String path) {
      return send("GET", path, null, "Authorization", "Bearer " + token);
    }

    Reply post(String path, Object body) {
      return send("POST", path, body, "Authorization", "Bearer " + token);
    }

    Reply post(String path) {
      return post(path, Map.of());
    }

    Reply put(String path, Object body) {
      return send("PUT", path, body, "Authorization", "Bearer " + token);
    }

    Reply delete(String path) {
      return send("DELETE", path, null, "Authorization", "Bearer " + token);
    }

    Live live() {
      return new Live(token);
    }
  }

  App as(String email) {
    var r =
        send("POST", "/api/auth/token", Map.of("email", email, "password", "demo1234")).ok();
    return new App(r.text("token"));
  }

  Reply send(String method, String path, Object body, String... headers) {
    var payload =
        body == null
            ? HttpRequest.BodyPublishers.noBody()
            : body instanceof byte[] b
                ? HttpRequest.BodyPublishers.ofByteArray(b)
                : HttpRequest.BodyPublishers.ofString(json.writeValueAsString(body));
    var q = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path)).method(method, payload);
    if (body != null && !(body instanceof byte[])) q.header("Content-Type", "application/json");
    if (headers.length > 0) q.headers(headers);
    try {
      var r = http.send(q.build(), HttpResponse.BodyHandlers.ofByteArray());
      var type = r.headers().firstValue("content-type").orElse("");
      var tree =
          type.contains("json") ? json.readTree(r.body()) : json.createObjectNode();
      return new Reply(r.statusCode(), tree, r);
    } catch (Exception e) {
      throw new IllegalStateException(e);
    }
  }

  /** A live connection and the messages it received. */
  class Live implements WebSocket.Listener, AutoCloseable {
    final BlockingQueue<JsonNode> messages = new LinkedBlockingQueue<>();
    final BlockingQueue<Integer> closed = new LinkedBlockingQueue<>();
    final WebSocket socket;

    Live(String token, String... headers) {
      var b = http.newWebSocketBuilder().header("Authorization", "Bearer " + token);
      for (var i = 0; i < headers.length; i += 2) b.header(headers[i], headers[i + 1]);
      socket = b.buildAsync(URI.create("ws://localhost:" + port + "/api/live"), this).join();
      next("ready");
    }

    @Override
    public CompletionStage<?> onText(WebSocket s, CharSequence text, boolean last) {
      messages.add(json.readTree(text.toString()));
      s.request(1);
      return null;
    }

    @Override
    public CompletionStage<?> onClose(WebSocket s, int code, String reason) {
      closed.add(code);
      return null;
    }

    JsonNode next(String topic) {
      try {
        var end = System.nanoTime() + Duration.ofSeconds(5).toNanos();
        while (true) {
          var m = messages.poll(end - System.nanoTime(), TimeUnit.NANOSECONDS);
          assertThat(m).as("live message about " + topic).isNotNull();
          if (m.path("topic").asString().equals(topic)) return m;
        }
      } catch (InterruptedException e) {
        throw new IllegalStateException(e);
      }
    }

    @Override
    public void close() {
      socket.abort();
    }
  }

  Reply upload(App app, String kind, String host, byte[] bytes) {
    var out = new java.io.ByteArrayOutputStream();
    out.writeBytes(
        "--b\r\nContent-Disposition: form-data; name=\"file\"; filename=\"f\"\r\n\r\n".getBytes());
    out.writeBytes(bytes);
    out.writeBytes("\r\n--b--\r\n".getBytes());
    return send(
        "POST",
        "/api/files?kind=" + kind + (host == null ? "" : "&hostId=" + host),
        out.toByteArray(),
        "Content-Type", "multipart/form-data; boundary=b", "Authorization", "Bearer " + app.token);
  }

  // ---- Common records ------------------------------------------------------------

  String today() {
    return "&from=" + now.startOfToday() + "&to=" + now.endOfToday();
  }

  Instant tomorrowAt(int hour) {
    return now.endOfToday().plus(Duration.ofHours(hour));
  }

  Map<String, Object> appointment(String host, String name, Instant start) {
    var form = new java.util.HashMap<String, Object>();
    form.putAll(Map.of("hostId", host, "visitorName", name, "categoryId", "diplomat"));
    form.putAll(Map.of("start", start, "minutes", 30, "onWall", false, "version", 0));
    form.putAll(Map.of("kind", "visit", "urgent", false, "speechWanted", false));
    return form;
  }

  Map<String, Object> event(String host, String kind, String title, Instant start) {
    var form = appointment(host, title, start);
    form.remove("categoryId");
    form.put("kind", kind);
    return form;
  }

  Map<String, Object> meeting(String host, String title, Instant start, String... people) {
    var form = new java.util.HashMap<String, Object>();
    form.putAll(Map.of("hostId", host, "title", title, "start", start, "minutes", 60));
    form.putAll(Map.of("inviteeIds", java.util.List.of(people), "organIds", java.util.List.of()));
    form.putAll(Map.of("guests", java.util.List.of(), "urgent", false, "speechWanted", false, "version", 0));
    return form;
  }

  /** A directorate with one post for each id. */
  Map<String, Object> directorate(String name, String... posts) {
    var all =
        java.util.Arrays.stream(posts)
            .map(p -> Map.of("id", p, "titleFr", p, "titleAr", p, "categoryId", "director", "seats", 1))
            .toList();
    return Map.of(
        "nameFr", name, "nameAr", name, "order", 3, "services", java.util.List.of(), "posts", all,
        "arToCheck", false);
  }

  Map<String, Object> person(String name, String post) {
    var form = new java.util.HashMap<String, Object>();
    form.putAll(Map.of("fullName", name, "titleFr", "Directeur", "titleAr", "مدير", "categoryId", "director"));
    form.putAll(Map.of("role", "director", "canBeSummoned", true, "version", 0));
    form.put("postId", post);
    return form;
  }

  Map<String, Object> visitor(String host, String name, String category) {
    return new java.util.HashMap<>(
        Map.of("hostId", host, "visitorName", name, "categoryId", category, "urgent", false));
  }

  Map<String, Object> folder(String host, String directorate) {
    return new java.util.HashMap<>(
        Map.of(
            "hostId", host, "subject", "Convention", "fromDirectorateId", directorate,
            "priority", "urgent", "version", 0));
  }
}
