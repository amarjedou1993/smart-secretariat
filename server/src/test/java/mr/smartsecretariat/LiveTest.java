package mr.smartsecretariat;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.catchThrowable;

import java.net.InetSocketAddress;
import java.net.Socket;
import java.net.http.WebSocketHandshakeException;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.concurrent.TimeUnit;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import org.junit.jupiter.api.Test;

class LiveTest extends ApiTest {
  @Test
  void aSummonArrivesAtOnceAndOnlyWhereItShould() throws Exception {
    var minister = as(MINISTER);
    try (var director = as(HERITAGE).live();
        var arts = as(ARTS).live();
        var sg = as(SG_DESK).live()) {
      var form = Map.of("hostId", "minister", "toPersonId", "p-heritage", "urgency", "urgent");
      var id = minister.post("/api/summons", form).ok().text("id");
      var m = director.next("summons");
      assertThat(m.path("id").asString()).isEqualTo(id);
      assertThat(m.path("hostId").asString()).isEqualTo("minister");
      assertThat(m.properties()).hasSize(3);
      assertThat(arts.messages.poll(300, TimeUnit.MILLISECONDS)).isNull();
      assertThat(sg.messages).isEmpty();
    }
  }

  @Test
  void theLobbyScreenHearsOnlyThatItsBoardChanged() {
    try (var wall = as(WALL).live()) {
      as(RECEPTION).post("/api/visits", visitor("minister", "Nom privé", "vip")).ok();
      assertThat(wall.next("wall").properties()).hasSize(1);
      assertThat(wall.messages).isEmpty();
    }
  }

  @Test
  void aRefusedActionSaysNothing() throws Exception {
    var minister = as(MINISTER);
    try (var live = minister.live()) {
      minister.post("/api/instructions",
              Map.of("hostId", "minister", "toPersonIds", List.of("p-arts", "nobody"), "title", "T", "priority", "normal"))
          .refused(404, "not-found");
      assertThat(live.messages.poll(300, TimeUnit.MILLISECONDS)).isNull();
      assertThat(as(ARTS).get("/api/instructions/mine").ok().body()).isEmpty();
    }
  }

  @Test
  void signingOutClosesTheConnection() throws Exception {
    var desk = as(DESK);
    try (var live = desk.live()) {
      desk.post("/api/auth/logout").ok();
      assertThat(live.closed.poll(5, TimeUnit.SECONDS)).isEqualTo(4401);
    }
  }

  @Test
  void aFrozenTabletHoldsNobody() throws Exception {
    var desk = as(DESK);
    try (var frozen = new Socket();
        var ignored = as(SG).live()) {
      frozen.setReceiveBufferSize(2048);
      frozen.connect(new InetSocketAddress("localhost", port));
      frozen
          .getOutputStream()
          .write(
              ("GET /api/live HTTP/1.1\r\nHost: localhost:" + port + "\r\nAuthorization: Bearer "
                      + desk.token + "\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                      + "Sec-WebSocket-Version: 13\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\n\r\n")
                  .getBytes(StandardCharsets.US_ASCII));
      assertThat(frozen.getInputStream().read()).isEqualTo('H');
      // Enough news to fill what lies between the server and the tablet.
      var start = System.nanoTime();
      for (int i = 0; i < 60_000; i++) {
        context.publishEvent(Changed.forCabinet("load", Office.minister, "x".repeat(200)));
      }
      assertThat(Duration.ofNanos(System.nanoTime() - start)).isLessThan(Duration.ofSeconds(4));
      desk.post("/api/visits", visitor("minister", "Après", "vip")).ok();
      assertThat(Duration.ofNanos(System.nanoTime() - start)).isLessThan(Duration.ofSeconds(8));
    }
  }

  @Test
  void strangersCannotConnect() {
    assertThat(refusal("not-a-token")).isEqualTo(401);
    // A page of another site, in the browser of someone signed in.
    assertThat(refusal(as(DESK).token, "Origin", "https://elsewhere.example")).isEqualTo(403);
  }

  private int refusal(String token, String... headers) {
    var e = catchThrowable(() -> new Live(token, headers));
    assertThat(e).hasCauseInstanceOf(WebSocketHandshakeException.class);
    return ((WebSocketHandshakeException) e.getCause()).getResponse().statusCode();
  }
}
