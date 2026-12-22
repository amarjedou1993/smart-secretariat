package mr.smartsecretariat.reception;

import java.time.Instant;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.security.Office;

/** kind visit: someone is received, and has a category. Otherwise visitorName is the event's title. */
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
    Kind kind,
    boolean urgent,
    String categoryDetail,
    String notes,
    boolean speechWanted,
    long version) {
  public enum Kind {
    visit,
    mission,
    protocol,
    ceremony,
    outsideMeeting
  }

  public enum Status {
    scheduled,
    done,
    cancelled
  }
}
