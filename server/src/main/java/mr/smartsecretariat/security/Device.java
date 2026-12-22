package mr.smartsecretariat.security;

import java.time.Instant;
import mr.smartsecretariat.common.Table;

/** A tablet or phone assigned to an account. */
@Table("devices")
public record Device(
    String id,
    String accountId,
    String tokenHash,
    String name,
    String platform,
    String version,
    String locale,
    Instant enrolledAt,
    Instant lastSeen) {}
