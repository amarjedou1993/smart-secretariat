package mr.smartsecretariat.live;

import jakarta.annotation.PreDestroy;
import jakarta.websocket.Session;
import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import mr.smartsecretariat.common.ServerSettings;
import mr.smartsecretariat.security.Sessions;
import mr.smartsecretariat.security.User;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.server.ServerHttpRequest;
import org.springframework.http.server.ServerHttpResponse;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.PingMessage;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketHandler;
import org.springframework.web.socket.WebSocketMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.config.annotation.EnableWebSocket;
import org.springframework.web.socket.config.annotation.WebSocketConfigurer;
import org.springframework.web.socket.config.annotation.WebSocketHandlerRegistry;
import org.springframework.web.socket.adapter.NativeWebSocketSession;
import org.springframework.web.socket.handler.ConcurrentWebSocketSessionDecorator;
import org.springframework.web.socket.handler.TextWebSocketHandler;
import org.springframework.web.socket.server.HandshakeInterceptor;
import tools.jackson.databind.json.JsonMapper;

/** The live connections (/api/live): one per open app, told of each change. */
@Component
public class LiveHub extends TextWebSocketHandler {
  private static final Logger log = LoggerFactory.getLogger(LiveHub.class);
  private static final CloseStatus SIGNED_OUT = new CloseStatus(4401, "signed-out");
  private static final String USER = "user";

  private record Client(WebSocketSession socket, User user) {}

  private final Map<String, Client> clients = new ConcurrentHashMap<>();
  // Nobody's action waits for the news to reach others: a frozen tablet on the
  // network would otherwise hold the secretary's tap until it is given up.
  private final ExecutorService sending =
      Executors.newFixedThreadPool(16, Thread.ofPlatform().name("live-", 1).daemon().factory());
  private final JsonMapper json;
  private final Sessions sessions;

  public LiveHub(JsonMapper json, Sessions sessions) {
    this.json = json;
    this.sessions = sessions;
  }

  @Override
  public void afterConnectionEstablished(WebSocketSession socket) throws IOException {
    var user = (User) socket.getAttributes().get(USER);
    // A slow device is dropped (and reconnects) instead of holding the others.
    if (socket instanceof NativeWebSocketSession n
        && n.getNativeSession() instanceof Session tomcat) {
      tomcat.getUserProperties().put("org.apache.tomcat.websocket.BLOCKING_SEND_TIMEOUT", 5_000L);
    }
    var safe = new ConcurrentWebSocketSessionDecorator(socket, 5_000, 64 * 1024);
    clients.put(socket.getId(), new Client(safe, user));
    // The session may have ended between the handshake and now.
    if (sessions.findById(user.sessionId()).isEmpty()) {
      safe.close(SIGNED_OUT);
      return;
    }
    send(clients.get(socket.getId()), new TextMessage("{\"topic\":\"ready\"}"));
  }

  @Override
  public void afterConnectionClosed(WebSocketSession socket, CloseStatus status) {
    clients.remove(socket.getId());
  }

  /** The connection only goes from the server to the app. */
  @Override
  protected void handleTextMessage(WebSocketSession socket, TextMessage message) {}

  /** After the commit: whoever reads again is sure to see the change. */
  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void changed(Changed c) {
    var body = new LinkedHashMap<String, Object>();
    body.put("topic", c.topic());
    if (c.hostId() != null) body.put("hostId", c.hostId());
    if (c.id() != null) body.put("id", c.id());
    var message = new TextMessage(json.writeValueAsString(body));
    clients.values().stream()
        .filter(k -> c.audience().test(k.user))
        .forEach(k -> sending.execute(() -> send(k, message)));
  }

  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void ended(Sessions.Ended e) {
    clients.values().stream()
        .filter(k -> e.sessionIds().contains(k.user.sessionId()))
        .forEach(k -> sending.execute(() -> close(k, SIGNED_OUT)));
  }

  /**
   * Finds lost connections, and closes those whose session expired or whose
   * account changed (the app reconnects with its new rights).
   */
  @Scheduled(fixedDelay = 30, timeUnit = TimeUnit.SECONDS)
  void check() {
    for (var k : List.copyOf(clients.values())) {
      var user = sessions.findById(k.user.sessionId());
      if (user.isEmpty()) {
        sending.execute(() -> close(k, SIGNED_OUT));
      } else if (!user.get().equals(k.user)) {
        sending.execute(() -> close(k, CloseStatus.SERVICE_RESTARTED));
      } else {
        // An office tablet stays signed in while it is on; a browser left
        // open does not, it needs someone using it.
        if (k.user.deviceId() != null) sessions.touch(k.user.sessionId());
        sending.execute(() -> send(k, new PingMessage()));
      }
    }
  }

  @PreDestroy
  void stop() {
    sending.shutdown();
  }

  private void send(Client k, WebSocketMessage<?> message) {
    try {
      if (k.socket.isOpen()) k.socket.sendMessage(message);
    } catch (Exception e) {
      log.debug("Live connection lost: {}", e.toString());
      close(k, CloseStatus.SESSION_NOT_RELIABLE);
    }
  }

  private void close(Client k, CloseStatus status) {
    clients.values().remove(k);
    try {
      k.socket.close(status);
    } catch (IOException e) {
      log.debug("Already closed: {}", e.toString());
    }
  }

  @Configuration
  @EnableWebSocket
  static class Config implements WebSocketConfigurer, HandshakeInterceptor {
    private final LiveHub hub;
    private final ServerSettings settings;

    Config(LiveHub hub, ServerSettings settings) {
      this.hub = hub;
      this.settings = settings;
    }

    /** Without allowed origins, only pages of this very server may connect. */
    @Override
    public void registerWebSocketHandlers(WebSocketHandlerRegistry registry) {
      registry
          .addHandler(hub, "/api/live")
          .addInterceptors(this)
          .setAllowedOrigins(settings.allowedOrigins().toArray(String[]::new));
    }

    @Override
    public boolean beforeHandshake(
        ServerHttpRequest request,
        ServerHttpResponse response,
        WebSocketHandler handler,
        Map<String, Object> attributes) {
      if (request.getPrincipal() instanceof Authentication a && a.getPrincipal() instanceof User u) {
        attributes.put(USER, u);
        return true;
      }
      return false;
    }

    @Override
    public void afterHandshake(
        ServerHttpRequest q, ServerHttpResponse r, WebSocketHandler h, Exception e) {}
  }
}
