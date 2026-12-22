package mr.smartsecretariat.admin;

import java.time.Instant;
import java.util.List;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.security.User;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Who did what, when. The server writes each line in the same transaction as
 * the action, so neither exists without the other; the database refuses any
 * change to a line.
 */
@RestController
public class Audit {
  private final Db db;
  private final Now now;

  public Audit(Db db, Now now) {
    this.db = db;
    this.now = now;
  }

  @Table("audit")
  public record Entry(
      long id,
      Instant at,
      AuditAction action,
      AuditAction.Area area,
      String actorUid,
      String actorName,
      String target,
      String detail) {}

  public void record(User actor, AuditAction action, String target, String detail) {
    record(actor.uid(), actor.displayName(), action, target, detail);
  }

  public void record(
      String actorUid, String actorName, AuditAction action, String target, String detail) {
    db.sql(
            "insert into audit (at, action, area, actor_uid, actor_name, target, detail)"
                + " values (?, ?, ?, ?, ?, ?, ?)",
            now.instant(),
            action,
            action.area,
            actorUid,
            actorName,
            target,
            detail)
        .update();
  }

  /** Newest first; {@code before} is the id of the last line already shown. */
  @GetMapping("/api/audit")
  public List<Entry> recent(
      @RequestParam(defaultValue = "500") int limit,
      @RequestParam(defaultValue = "9223372036854775807") long before) {
    return db.list(
        Entry.class,
        "where id < ? order by id desc limit ?",
        before,
        Math.clamp(limit, 1, 500));
  }
}
