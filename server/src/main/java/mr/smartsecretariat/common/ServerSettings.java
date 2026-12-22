package mr.smartsecretariat.common;

import java.time.Duration;
import java.time.ZoneId;
import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;

/** How this installation is set up (application.yaml, environment). */
@ConfigurationProperties("smartsec")
public record ServerSettings(
    ZoneId zone,
    String pepper,
    boolean secureCookies,
    List<String> allowedOrigins,
    Duration webIdle,
    Duration webMax,
    Duration deviceIdle,
    Duration deviceMax,
    Duration enrolmentCodeLife,
    String adminEmail,
    String adminPassword) {

  public ServerSettings {
    if (pepper == null || pepper.length() < 32) {
      throw new IllegalStateException(
          "SMARTSEC_PEPPER must be set to a random secret of at least 32 characters"
              + " (for example: openssl rand -base64 48)");
    }
    allowedOrigins = allowedOrigins == null ? List.of() : allowedOrigins;
  }
}
