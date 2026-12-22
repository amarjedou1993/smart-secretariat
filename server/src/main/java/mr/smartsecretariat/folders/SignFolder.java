package mr.smartsecretariat.folders;

import java.time.Instant;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.User;

/** A paper parapheur. It is signed on paper; the server follows where it is. */
@Table("folders")
public record SignFolder(
    String id,
    Office hostId,
    String subject,
    String fromDirectorateId,
    String fromNameFr,
    String fromNameAr,
    Priority priority,
    Instant dueAt,
    String photo,
    String note,
    Instant receivedAt,
    String receivedBy,
    Status status,
    String remark,
    Instant decidedAt,
    Instant wantedAt,
    Instant broughtAt,
    Instant handedBackAt,
    Instant visaAt,
    String visaBy,
    long version) {

  public enum Priority {
    normal,
    urgent,
    veryUrgent
  }

  public enum Status {
    waiting,
    signed,
    returned,
    handedBack
  }

  /** The office that has it, the SG who sent it on, and the directorate it came from. */
  public boolean visibleTo(User u) {
    return u.inCabinet(hostId)
        || (visaAt != null && u.inCabinet(Office.sg))
        || (u.role().isStaff() && fromDirectorateId.equals(u.directorateId()));
  }
}
