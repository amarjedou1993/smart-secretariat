package mr.smartsecretariat.reception;

import java.time.Instant;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.security.Office;

@Table("appointments")
public record Appointment(
    String id,
    Office hostId,
    String visitorName,
    String organisation,
    String categoryId,
    String subject,
    String location,
    Instant start,
    int minutes,
    Status status,
    Instant rescheduledFrom,
    String createdBy,
    String audienceId,
    boolean onWall,
    String seriesId,
    long version) {
  public enum Status {
    scheduled,
    done,
    cancelled
  }
}
