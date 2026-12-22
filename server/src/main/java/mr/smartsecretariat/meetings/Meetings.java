package mr.smartsecretariat.meetings;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.Contact;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.User;
import mr.smartsecretariat.staff.Instructions;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Meetings convened by an office, the answers of those invited, and the decisions. */
@RestController
@RequestMapping("/api/meetings")
@Transactional
public class Meetings {
  private final Db db;
  private final Now now;
  private final Instructions instructions;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Meetings(
      Db db,
      Now now,
      Instructions instructions,
      Audit audit,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.instructions = instructions;
    this.audit = audit;
    this.events = events;
  }

  public enum Response {
    pending,
    present,
    absent,
    /** Someone attends in their place (delegate). */
    represented
  }

  public record Invitee(
      String personId,
      String name,
      String titleFr,
      String titleAr,
      Response response,
      String delegate,
      Instant respondedAt) {}

  public record Decision(
      String id,
      String text,
      String personId,
      String personName,
      Instant dueAt,
      String instructionId) {}

  @Table("meetings")
  public record Meeting(
      String id,
      Office hostId,
      String title,
      String agenda,
      String location,
      Instant start,
      int minutes,
      Instant createdAt,
      String createdBy,
      List<Invitee> invitees,
      List<Decision> decisions,
      boolean cancelled,
      Instant closedAt,
      List<String> organIds,
      List<Contact> guests,
      String requestId,
      boolean urgent,
      boolean speechWanted,
      long version) {
    Set<String> inviteeIds() {
      return invitees.stream().map(Invitee::personId).collect(Collectors.toSet());
    }
  }

  /** hostId counts at creation only; version at modification only. */
  public record Form(
      @NotNull Office hostId,
      @NotBlank @Size(max = 300) String title,
      @Size(max = 5000) String agenda,
      @Size(max = 200) String location,
      @NotNull Instant start,
      @Min(5) @Max(1440) int minutes,
      @NotNull @Size(max = 200) Set<@NotBlank String> inviteeIds,
      @NotNull @Size(max = 50) List<@NotBlank String> organIds,
      @NotNull @Valid @Size(max = 200) List<Contact> guests,
      boolean urgent,
      boolean speechWanted,
      long version) {}

  public record Answer(@NotNull Response response, @Size(max = 200) String delegate) {}

  public record NewDecision(
      @NotBlank @Size(max = 500) String text,
      String personId,
      Instant dueAt,
      boolean asInstruction) {}

  @GetMapping
  @Transactional(readOnly = true)
  public List<Meeting> office(@AuthenticationPrincipal User me, @RequestParam Office hostId) {
    User.must(me.readsAgenda(hostId));
    // The 300 latest, soonest first.
    return db
        .list(Meeting.class, "where host_id = ? order by start desc limit 300", hostId)
        .reversed();
  }

  @GetMapping("/mine")
  @Transactional(readOnly = true)
  public List<Meeting> mine(@AuthenticationPrincipal User me) {
    if (me.personId() == null) return List.of();
    return db
        .list(
            Meeting.class,
            "where invitees @> jsonb_build_array(jsonb_build_object('personId', ?::text))"
                + " order by start desc limit 300",
            me.personId())
        .reversed();
  }

  @PostMapping
  public Meeting convene(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    me.mustBeInCabinet(f.hostId());
    return convene(me, f, null);
  }

  /** Whoever calls this has checked the right to convene. */
  Meeting convene(User me, Form f, String requestId) {
    var m =
        db.insert(
            new Meeting(
                Text.id(),
                f.hostId(),
                f.title().strip(),
                Text.clean(f.agenda()),
                Text.clean(f.location()),
                f.start(),
                f.minutes(),
                now.instant(),
                me.displayName(),
                invite(f.inviteeIds(), List.of()),
                List.of(),
                false,
                null,
                f.organIds(),
                f.guests(),
                requestId,
                f.urgent(),
                f.speechWanted(),
                0));
    audit.record(me, AuditAction.meetingConvened, m.title, null);
    return changed(m, Set.of());
  }

  /** The answers already given are kept for the people still invited. */
  @PutMapping("/{id}")
  public Meeting save(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Form f) {
    var before = open(me, id);
    var m =
        db.update(Meeting.class, id)
            .ifVersion(f.version())
            .set("title", f.title().strip())
            .set("agenda", Text.clean(f.agenda()))
            .set("location", Text.clean(f.location()))
            .set("start", f.start())
            .set("minutes", f.minutes())
            .set("invitees", invite(f.inviteeIds(), before.invitees))
            .set("organIds", f.organIds())
            .set("guests", f.guests())
            .set("urgent", f.urgent())
            .set("speechWanted", f.speechWanted())
            .run();
    audit.record(me, AuditAction.meetingEdited, m.title, null);
    // Those no longer invited must see it disappear.
    return changed(m, before.inviteeIds());
  }

  private List<Invitee> invite(Set<String> ids, List<Invitee> before) {
    Map<String, Invitee> known =
        before.stream().collect(Collectors.toMap(Invitee::personId, i -> i));
    var out = new ArrayList<Invitee>();
    for (var id : ids) {
      var old = known.get(id);
      if (old != null) {
        out.add(old);
        continue;
      }
      var p = db.get(Person.class, id);
      if (!p.active()) throw ApiException.invalid("wrong-person");
      out.add(
          new Invitee(
              p.id(), p.fullName(), p.titleFr(), p.titleAr(), Response.pending, null, null));
    }
    return out;
  }

  @PostMapping("/{id}/cancel")
  public Meeting cancel(@AuthenticationPrincipal User me, @PathVariable String id) {
    open(me, id);
    var m = db.update(Meeting.class, id).set("cancelled", true).run();
    audit.record(me, AuditAction.meetingCancelled, m.title, null);
    return changed(m, Set.of());
  }

  /** The invited person answers. The row is locked: two answers at once both count. */
  @PostMapping("/{id}/respond")
  public Meeting respond(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Answer body) {
    var m = db.lock(Meeting.class, id);
    if (me.personId() == null || !m.inviteeIds().contains(me.personId())) {
      throw ApiException.notFound();
    }
    if (m.cancelled || m.closedAt != null) throw ApiException.wrongState();
    if (body.response() == Response.pending) throw ApiException.invalid("invalid");
    var delegate = body.response() == Response.represented ? Text.clean(body.delegate()) : null;
    var invitees =
        m.invitees.stream()
            .map(
                i ->
                    !me.isPerson(i.personId)
                        ? i
                        : new Invitee(
                            i.personId,
                            i.name,
                            i.titleFr,
                            i.titleAr,
                            body.response(),
                            delegate,
                            now.instant()))
            .toList();
    return changed(db.update(Meeting.class, id).set("invitees", invitees).run(), Set.of());
  }

  /** With a person and asInstruction, it is also sent to them as an instruction. */
  @PostMapping("/{id}/decisions")
  public Meeting decide(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @Valid @RequestBody NewDecision body) {
    var m = open(me, id);
    var text = body.text().strip();
    Person person =
        Text.clean(body.personId()) == null ? null : db.get(Person.class, body.personId());
    String instructionId = null;
    if (person != null && body.asInstruction()) {
      instructionId =
          instructions
              .send(
                  me,
                  new Instructions.Form(
                      m.hostId,
                      Set.of(person.id()),
                      text,
                      m.title,
                      Instructions.Priority.normal,
                      body.dueAt(),
                      null,
                      null))
              .getFirst()
              .id();
    }
    var decisions = new ArrayList<>(m.decisions);
    decisions.add(
        new Decision(
            Text.id(),
            text,
            person == null ? null : person.id(),
            person == null ? null : person.fullName(),
            body.dueAt(),
            instructionId));
    audit.record(me, AuditAction.decisionRecorded, m.title, text);
    return changed(db.update(Meeting.class, id).set("decisions", decisions).run(), Set.of());
  }

  @DeleteMapping("/{id}/decisions/{decisionId}")
  public Meeting removeDecision(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @PathVariable String decisionId) {
    var m = open(me, id);
    var gone =
        m.decisions.stream()
            .filter(d -> d.id.equals(decisionId))
            .findFirst()
            .orElseThrow(ApiException::notFound);
    var rest = m.decisions.stream().filter(d -> d != gone).toList();
    audit.record(me, AuditAction.decisionRemoved, m.title, gone.text);
    return changed(db.update(Meeting.class, id).set("decisions", rest).run(), Set.of());
  }

  /** Closes the minutes: the decisions are final. */
  @PostMapping("/{id}/close")
  public Meeting close(@AuthenticationPrincipal User me, @PathVariable String id) {
    open(me, id);
    var m = db.update(Meeting.class, id).set("closedAt", now.instant()).run();
    audit.record(me, AuditAction.meetingClosed, m.title, null);
    return changed(m, Set.of());
  }

  /** Locks a meeting this person may change, neither cancelled nor closed. */
  private Meeting open(User me, String id) {
    var m = db.lock(Meeting.class, id);
    if (!me.inCabinet(m.hostId)) throw ApiException.notFound();
    if (m.cancelled || m.closedAt != null) throw ApiException.wrongState();
    return m;
  }

  private Meeting changed(Meeting m, Set<String> alsoTo) {
    events.publishEvent(
        Changed.forCabinet("meetings", m.hostId, m.id)
            .or(u -> u.seesCalendar(m.hostId))
            .orPeople(m.inviteeIds())
            .orPeople(alsoTo));
    return m;
  }
}
