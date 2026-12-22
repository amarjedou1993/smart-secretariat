package mr.smartsecretariat.staff;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Files;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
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

/** Instructions from an office to staff: one record per person, sharing a groupId. */
@RestController
@RequestMapping("/api/instructions")
@Transactional
public class Instructions {
  private final Db db;
  private final Now now;
  private final Files files;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Instructions(
      Db db, Now now, Files files, Audit audit, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.files = files;
    this.audit = audit;
    this.events = events;
  }

  public enum Priority {
    normal,
    high,
    urgent
  }

  public enum Status {
    sent,
    acknowledged,
    inProgress,
    blocked,
    done,
    validated,
    cancelled
  }

  private static final Status[] IN_HAND = {
    Status.sent, Status.acknowledged, Status.inProgress, Status.blocked
  };
  private static final Set<Status> REPORTS =
      Set.of(Status.acknowledged, Status.inProgress, Status.blocked, Status.done);

  /** One recording: the address given by POST /api/files?kind=voice, and its length. */
  public record Recording(@NotBlank String file, @Min(1) @Max(600) int seconds) {}

  /** recordings: in the order they were made. title may then be null. */
  @Table("instructions")
  public record Instruction(
      String id,
      Office hostId,
      String groupId,
      String title,
      String details,
      String toPersonId,
      String toName,
      String fromName,
      Priority priority,
      Instant dueAt,
      Instant createdAt,
      Status status,
      String progressNote,
      String reviewNote,
      Instant updatedAt,
      List<Recording> recordings,
      long version) {}

  /** A title, or at least one recording. */
  public record Form(
      @NotNull Office hostId,
      @NotEmpty @Size(max = 200) Set<@NotBlank String> toPersonIds,
      @Size(max = 500) String title,
      @Size(max = 5000) String details,
      @NotNull Priority priority,
      Instant dueAt,
      @Size(max = 10) List<@NotNull @Valid Recording> recordings) {}

  public record Report(@NotNull Status status, @Size(max = 2000) String note) {}

  public record Note(@Size(max = 2000) String note) {}

  @GetMapping
  @Transactional(readOnly = true)
  public List<Instruction> sent(
      @AuthenticationPrincipal User me, @RequestParam Office hostId) {
    me.mustBeInCabinet(hostId);
    return db.list(
        Instruction.class, "where host_id = ? order by created_at desc, id limit 500", hostId);
  }

  @GetMapping("/mine")
  @Transactional(readOnly = true)
  public List<Instruction> mine(@AuthenticationPrincipal User me) {
    return db.list(
        Instruction.class,
        "where to_person_id = ? order by created_at desc, id limit 500",
        me.personId());
  }

  @PostMapping
  public List<Instruction> send(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    me.mustBeInCabinet(f.hostId());
    var title = Text.clean(f.title());
    var recordings =
        (f.recordings() == null ? List.<Recording>of() : f.recordings())
            .stream()
                .map(
                    r ->
                        new Recording(
                            files.check(r.file(), Files.Kind.voice, f.hostId()), r.seconds()))
                .toList();
    if (title == null && recordings.isEmpty()) throw ApiException.invalid("invalid");
    var group = Text.id();
    var out = new ArrayList<Instruction>();
    for (var personId : f.toPersonIds()) {
      var p = db.get(Person.class, personId);
      if (!p.active() || p.role().isPrincipal() && p.role().office() == f.hostId()) {
        throw ApiException.invalid("wrong-person");
      }
      out.add(
          db.insert(
              new Instruction(
                  Text.id(),
                  f.hostId(),
                  group,
                  title,
                  Text.clean(f.details()),
                  p.id(),
                  p.fullName(),
                  me.displayName(),
                  f.priority(),
                  f.dueAt(),
                  now.instant(),
                  Status.sent,
                  null,
                  null,
                  null,
                  recordings,
                  0)));
    }
    audit.record(
        me,
        AuditAction.instructionSent,
        out.stream().map(Instruction::toName).collect(Collectors.joining(", ")),
        title);
    out.forEach(this::changed);
    return out;
  }

  /** The person moves it forward. */
  @PostMapping("/{id}/report")
  public Instruction report(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Report body) {
    var i = db.get(Instruction.class, id);
    if (!me.isPerson(i.toPersonId)) throw ApiException.notFound();
    if (!REPORTS.contains(body.status())) throw ApiException.invalid("invalid");
    var note = Text.clean(body.note());
    var change =
        db.update(Instruction.class, id)
            .whenStatus(IN_HAND)
            .set("status", body.status())
            .set("updatedAt", now.instant());
    if (note != null) change.set("progressNote", note);
    return changed(change.run());
  }

  @PostMapping("/{id}/validate")
  public Instruction validate(@AuthenticationPrincipal User me, @PathVariable String id) {
    office(me, id);
    var i =
        db.update(Instruction.class, id)
            .whenStatus(Status.done)
            .set("status", Status.validated)
            .set("updatedAt", now.instant())
            .run();
    audit.record(me, AuditAction.instructionValidated, i.toName, i.title);
    return changed(i);
  }

  @PostMapping("/{id}/send-back")
  public Instruction sendBack(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Note body) {
    office(me, id);
    var i =
        db.update(Instruction.class, id)
            .whenStatus(Status.done)
            .set("status", Status.inProgress)
            .set("reviewNote", Text.clean(body.note()))
            .set("updatedAt", now.instant())
            .run();
    audit.record(me, AuditAction.instructionSentBack, i.toName, i.title);
    return changed(i);
  }

  @PostMapping("/{id}/withdraw")
  public Instruction withdraw(@AuthenticationPrincipal User me, @PathVariable String id) {
    office(me, id);
    var i =
        db.update(Instruction.class, id)
            .when("status not in ('validated', 'cancelled')")
            .set("status", Status.cancelled)
            .set("updatedAt", now.instant())
            .run();
    audit.record(me, AuditAction.instructionWithdrawn, i.toName, i.title);
    return changed(i);
  }

  private void office(User me, String id) {
    if (!me.inCabinet(db.get(Instruction.class, id).hostId)) throw ApiException.notFound();
  }

  private Instruction changed(Instruction i) {
    events.publishEvent(
        Changed.forCabinet("instructions", i.hostId, i.id).orPeople(Set.of(i.toPersonId)));
    return i;
  }
}
