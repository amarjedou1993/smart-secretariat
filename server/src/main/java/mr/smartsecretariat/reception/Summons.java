package mr.smartsecretariat.reception;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.Set;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Calling members of staff to the office. */
@RestController
@RequestMapping("/api/summons")
@Transactional
public class Summons {
  private final Db db;
  private final Now now;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Summons(Db db, Now now, Audit audit, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.audit = audit;
    this.events = events;
  }

  public enum Urgency {
    normal,
    urgent,
    immediate
  }

  public enum Status {
    sent,
    coming,
    delayed,
    unavailable,
    arrived,
    cancelled
  }

  private static final Status[] OPEN = {Status.sent, Status.coming, Status.delayed};
  private static final Set<Status> ANSWERS =
      Set.of(Status.coming, Status.delayed, Status.unavailable);

  @Table("summons")
  public record Summon(
      String id,
      Office hostId,
      String toPersonId,
      String toName,
      String fromName,
      Urgency urgency,
      String note,
      Instant createdAt,
      Status status,
      Instant respondedAt,
      Integer etaMinutes) {}

  public record Form(
      @NotNull Office hostId,
      @NotBlank String toPersonId,
      @NotNull Urgency urgency,
      @Size(max = 1000) String note) {}

  public record Reply(@NotNull Status status, @Min(1) @Max(480) Integer etaMinutes) {}

  /** Sent by an office in [from, to), newest first. */
  @GetMapping
  @Transactional(readOnly = true)
  public List<Summon> sent(
      @AuthenticationPrincipal User me,
      @RequestParam Office hostId,
      @RequestParam Instant from,
      @RequestParam Instant to) {
    me.mustBeInCabinet(hostId);
    Agenda.checkRange(from, to);
    return db.list(
        Summon.class,
        "where host_id = ? and created_at >= ? and created_at < ? order by created_at desc",
        hostId,
        from,
        to);
  }

  /** Received today by the signed-in person, newest first. */
  @GetMapping("/mine")
  @Transactional(readOnly = true)
  public List<Summon> mine(@AuthenticationPrincipal User me) {
    return db.list(
        Summon.class,
        "where to_person_id = ? and created_at >= ? order by created_at desc",
        me.personId(),
        now.startOfToday());
  }

  @PostMapping
  public Summon send(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    me.mustBeInCabinet(f.hostId());
    var p = db.get(Person.class, f.toPersonId());
    if (!p.active()
        || !p.canBeSummoned()
        || p.role() == Role.minister
        || p.role().office() == f.hostId() && p.role().isPrincipal()) {
      throw ApiException.invalid("cannot-be-summoned");
    }
    var s =
        db.insert(
            new Summon(
                Text.id(),
                f.hostId(),
                p.id(),
                p.fullName(),
                me.displayName(),
                f.urgency(),
                Text.clean(f.note()),
                now.instant(),
                Status.sent,
                null,
                null));
    audit.record(me, AuditAction.summonSent, p.fullName(), null);
    return changed(s);
  }

  /** The person summoned answers: coming, delayed (with minutes) or unavailable. */
  @PostMapping("/{id}/reply")
  public Summon reply(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Reply body) {
    var s = db.get(Summon.class, id);
    if (!me.isPerson(s.toPersonId)) throw ApiException.notFound();
    if (!ANSWERS.contains(body.status())) throw ApiException.invalid("invalid");
    return changed(
        db.update(Summon.class, id)
            .whenStatus(OPEN)
            .set("status", body.status())
            .set("etaMinutes", body.status() == Status.delayed ? body.etaMinutes() : null)
            .set("respondedAt", now.instant())
            .run());
  }

  @PostMapping("/{id}/arrived")
  public Summon arrived(@AuthenticationPrincipal User me, @PathVariable String id) {
    return close(me, id, Status.arrived);
  }

  @PostMapping("/{id}/withdraw")
  public Summon withdraw(@AuthenticationPrincipal User me, @PathVariable String id) {
    var s = close(me, id, Status.cancelled);
    audit.record(me, AuditAction.summonWithdrawn, s.toName(), null);
    return s;
  }

  private Summon close(User me, String id, Status status) {
    var s = db.get(Summon.class, id);
    if (!me.inCabinet(s.hostId)) throw ApiException.notFound();
    return changed(
        db.update(Summon.class, id)
            .when("status not in ('arrived', 'cancelled')")
            .set("status", status)
            .set("respondedAt", now.instant())
            .run());
  }

  private Summon changed(Summon s) {
    events.publishEvent(
        Changed.forCabinet("summons", s.hostId, s.id).orPeople(Set.of(s.toPersonId)));
    return s;
  }
}
