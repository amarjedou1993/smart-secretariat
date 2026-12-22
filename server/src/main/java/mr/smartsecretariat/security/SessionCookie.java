package mr.smartsecretariat.security;

import java.time.Duration;
import mr.smartsecretariat.common.ServerSettings;
import org.springframework.http.ResponseCookie;
import org.springframework.stereotype.Component;

/** The browser's session cookie: out of reach of scripts and of other sites. */
@Component
public class SessionCookie {
  private final boolean secure;
  private final Duration life;

  public SessionCookie(ServerSettings settings) {
    secure = settings.secureCookies();
    life = settings.webMax();
  }

  public String name() {
    return secure ? "__Host-session" : "session";
  }

  public ResponseCookie holding(String token) {
    return build(token, life);
  }

  public ResponseCookie cleared() {
    return build("", Duration.ZERO);
  }

  private ResponseCookie build(String value, Duration age) {
    return ResponseCookie.from(name(), value)
        .httpOnly(true)
        .secure(secure)
        .sameSite("Strict")
        .path("/")
        .maxAge(age)
        .build();
  }
}
