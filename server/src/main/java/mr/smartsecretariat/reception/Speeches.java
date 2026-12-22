package mr.smartsecretariat.reception;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Files;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Permission;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** The speeches (PDF) attached to an appointment or a meeting. */
@RestController
@RequestMapping("/api/speeches")
@Transactional
public class Speeches {
  private final Db db;
  private final Now now;
  private final SharedAgenda calendar;
  private final Files files;
  private final Notices notices;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Speeches(
      Db db,
      Now now,
      SharedAgenda calendar,
      Files files,
      Notices notices,
      Audit audit,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.calendar = calendar;
    this.files = files;
    this.notices = notices;
    this.audit = audit;
    this.events = events;
  }

  /** number: 1, 2, 3… for one event; the highest is the current version. */
  @Table("speeches")
  public record Speech(
      String id,
      Office hostId,
      String appointmentId,
      String meetingId,
      String file,
      String name,
      boolean urgent,
      int number,
      String uploadedBy,
      String uploadedByName,
      Instant uploadedAt) {}

  /** file: the address given by POST /api/files?kind=speech. One of the two ids. */
  public record Form(
      String appointmentId,
      String meetingId,
      @NotBlank String file,
      @NotBlank @Size(max = 200) String name,
      boolean urgent) {}

  /** All versions, newest first. */
  @GetMapping
  @Transactional(readOnly = true)
  public List<Speech> office(@AuthenticationPrincipal User me, @RequestParam Office hostId) {
    User.must(me.readsSpeeches(hostId));
    return db.list(
        Speech.class, "where host_id = ? order by uploaded_at desc, id limit 500", hostId);
  }

  @PostMapping
  public Speech add(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    var e = calendar.find(me, Text.clean(f.appointmentId()), Text.clean(f.meetingId()));
    User.must(mayWrite(me, e.hostId()));
    if (!e.open()) throw ApiException.wrongState();
    var file = files.check(f.file(), Files.Kind.speech, e.hostId());
    db.lockName("speech:" + e.id());
    var number =
        db.sql(
                "select coalesce(max(number), 0) + 1 from speeches"
                    + " where appointment_id = ? or meeting_id = ?",
                e.id(),
                e.id())
            .query(Integer.class)
            .single();
    var s =
        db.insert(
            new Speech(
                Text.id(),
                e.hostId(),
                e.meeting() ? null : e.id(),
                e.meeting() ? e.id() : null,
                file,
                f.name().strip(),
                f.urgent(),
                number,
                me.uid(),
                me.displayName(),
                now.instant()));
    audit.record(me, AuditAction.speechAdded, e.title(), s.name() + " (v" + number + ")");
    notices.speechAdded(me, e, s);
    changed(s);
    return s;
  }

  /** A version sent by mistake; the previous one becomes current again. */
  @DeleteMapping("/{id}")
  public void remove(@AuthenticationPrincipal User me, @PathVariable String id) {
    var s = db.get(Speech.class, id);
    if (!me.readsSpeeches(s.hostId)) throw ApiException.notFound();
    User.must(mayWrite(me, s.hostId));
    db.sql("delete from speeches where id = ?", id).update();
    files.deleteUnused(s.file);
    audit.record(me, AuditAction.speechRemoved, s.name, "v" + s.number);
    changed(s);
  }

  private static boolean mayWrite(User me, Office host) {
    return me.inCabinet(host) || me.may(Permission.speeches, host);
  }

  private void changed(Speech s) {
    events.publishEvent(new Changed("speeches", s.hostId, s.id, u -> u.readsSpeeches(s.hostId)));
  }
}
