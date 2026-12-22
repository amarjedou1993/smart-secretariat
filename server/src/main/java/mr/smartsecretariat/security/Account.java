package mr.smartsecretariat.security;

import java.time.Instant;
import mr.smartsecretariat.common.Table;

/** An account as stored. Never sent to the apps as such: it holds the secret's hash. */
@Table("accounts")
public record Account(
    String id,
    Kind kind,
    Role role,
    String personId,
    String displayName,
    String initials,
    String email,
    String secretHash,
    boolean secretProvisional,
    int failedAttempts,
    Instant lockedUntil,
    Instant createdAt) {
  public enum Kind {
    device,
    dashboard
  }
}
