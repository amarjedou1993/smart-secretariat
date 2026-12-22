package mr.smartsecretariat.meetings;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.Contact;
import mr.smartsecretariat.directory.Directory.Organ;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.reception.Agenda;
import mr.smartsecretariat.reception.Appointment;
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

/**
 * Staff ask an office for an audience, or for a meeting to be convened. The
 * office accepts, proposes another time or declines; accepting creates the
 * appointment or the meeting in the same step.
 */
@RestController
@RequestMapping("/api/audiences")
@Transactional
public class Audiences {
  private final Db db;
  private final Now now;
  private final Agenda agenda;
  private final Meetings meetings;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Audiences(
      Db db,
      Now now,
      Agenda agenda,
      Meetings meetings,
      Audit audit,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.agenda = agenda;
    this.meetings = meetings;
    this.audit = audit;
    this.events = events;
  }

  public enum Kind {
    audience,
    meeting
  }

  public enum Status {
    pending,
    accepted,
    proposed,
    declined,
    cancelled
  }

  @Table("audiences")
  public record AudienceRequest(
      String id,
      Office hostId,
      Kind kind,
      String fromUid,
      String fromPersonId,
      String fromName,
      String fromTitleFr,
      String fromTitleAr,
      String subject,
      boolean urgent,
      int minutes,
      List<Instant> preferred,
      String requesterNote,
      Instant createdAt,
      Status status,
      Instant scheduledStart,
      String note,
      String decidedBy,
      Instant decidedAt,
      String appointmentId,
      List<String> organIds,
      List<String> attendeeIds,
      String meetingId,
      long version) {}

  /** organIds and attendeeIds only count for a meeting. */
  public record Form(
      @NotNull Office hostId,
      @NotNull Kind kind,
      @NotBlank @Size(max = 500) String subject,
      boolean urgent,
      @Min(5) @Max(1440) int minutes,
      @NotNull @Size(max = 5) List<@NotNull Instant> preferred,
      @Size(max = 50) List<@NotBlank String> organIds,
      @Size(max = 100) List<@NotBlank String> attendeeIds) {}

  public record At(
      @NotNull Instant start, @Size(max = 2000) String note, @Size(max = 200) String location) {}

  public record Note(@Size(max = 2000) String note) {}

  @GetMapping
  @Transactional(readOnly = true)
  public List<AudienceRequest> office(
      @AuthenticationPrincipal User me, @RequestParam Office hostId) {
    User.must(me.readsAgenda(hostId));
    return db.list(
        AudienceRequest.class, "where host_id = ? order by created_at desc limit 300", hostId);
  }

  @GetMapping("/mine")
  @Transactional(readOnly = true)
  public List<AudienceRequest> mine(@AuthenticationPrincipal User me) {
    return db.list(
        AudienceRequest.class,
        "where from_person_id = ? order by created_at desc limit 300",
        me.personId());
  }

  /** Always in the name of the signed-in person. */
  @PostMapping
  public AudienceRequest ask(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    User.must(me.role().isStaff() && me.personId() != null && me.role().office() != f.hostId());
    var p = db.get(Person.class, me.personId());
    var meeting = f.kind() == Kind.meeting;
    var r =
        db.insert(
            new AudienceRequest(
                Text.id(),
                f.hostId(),
                f.kind(),
                me.uid(),
                p.id(),
                p.fullName(),
                p.titleFr(),
                p.titleAr(),
                f.subject().strip(),
                f.urgent(),
                f.minutes(),
                f.preferred(),
                null,
                now.instant(),
                Status.pending,
                null,
                null,
                null,
                null,
                null,
                meeting && f.organIds() != null ? f.organIds() : List.of(),
                meeting && f.attendeeIds() != null ? f.attendeeIds() : List.of(),
                null,
                0));
    audit.record(
        me,
        meeting ? AuditAction.meetingRequested : AuditAction.audienceRequested,
        r.fromName,
        r.subject);
    return changed(r);
  }

  // ---- The office ------------------------------------------------------------

  @PostMapping("/{id}/accept")
  public AudienceRequest accept(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody At body) {
    var r = toDecide(me, id);
    var done = schedule(me, r, body.start(), body.location());
    return decided(
        me,
        AuditAction.audienceAccepted,
        done.set("note", Text.clean(body.note()))
            .set("decidedBy", me.displayName())
            .set("decidedAt", now.instant())
            .run());
  }

  @PostMapping("/{id}/propose")
  public AudienceRequest propose(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody At body) {
    toDecide(me, id);
    return decided(
        me,
        AuditAction.audienceProposed,
        db.update(AudienceRequest.class, id)
            .set("status", Status.proposed)
            .set("scheduledStart", body.start())
            .set("note", Text.clean(body.note()))
            .set("decidedBy", me.displayName())
            .set("decidedAt", now.instant())
            .run());
  }

  @PostMapping("/{id}/decline")
  public AudienceRequest decline(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Note body) {
    toDecide(me, id);
    return decided(
        me,
        AuditAction.audienceDeclined,
        db.update(AudienceRequest.class, id)
            .set("status", Status.declined)
            .set("scheduledStart", null)
            .set("note", Text.clean(body.note()))
            .set("decidedBy", me.displayName())
            .set("decidedAt", now.instant())
            .run());
  }

  // ---- The person who asked -----------------------------------------------------

  /** Accepts the time the office proposed: exactly that one. */
  @PostMapping("/{id}/confirm")
  public AudienceRequest confirm(@AuthenticationPrincipal User me, @PathVariable String id) {
    var r = own(me, id, Status.proposed);
    return changed(schedule(me, r, r.scheduledStart, null).run());
  }

  @PostMapping("/{id}/ask-another")
  public AudienceRequest askAnother(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody At body) {
    own(me, id, Status.proposed);
    return changed(
        db.update(AudienceRequest.class, id)
            .set("status", Status.pending)
            .set("preferred", List.of(body.start()))
            .set("requesterNote", Text.clean(body.note()))
            .set("scheduledStart", null)
            .run());
  }

  @PostMapping("/{id}/cancel")
  public AudienceRequest cancel(@AuthenticationPrincipal User me, @PathVariable String id) {
    own(me, id, Status.pending, Status.proposed);
    return changed(
        db.update(AudienceRequest.class, id).set("status", Status.cancelled).run());
  }

  // ---------------------------------------------------------------------------------

  private AudienceRequest toDecide(User me, String id) {
    var r = db.lock(AudienceRequest.class, id);
    if (!me.inCabinet(r.hostId)) throw ApiException.notFound();
    if (r.status != Status.pending && r.status != Status.proposed) {
      throw ApiException.wrongState();
    }
    return r;
  }

  private AudienceRequest own(User me, String id, Status... allowed) {
    var r = db.lock(AudienceRequest.class, id);
    if (!me.isPerson(r.fromPersonId)) throw ApiException.notFound();
    if (!Set.of(allowed).contains(r.status)) throw ApiException.wrongState();
    return r;
  }

  /** Creates the appointment or the meeting, and marks the request accepted. */
  private Db.Change<AudienceRequest> schedule(
      User me, AudienceRequest r, Instant start, String location) {
    var change =
        db.update(AudienceRequest.class, r.id)
            .set("status", Status.accepted)
            .set("scheduledStart", start);
    if (r.kind == Kind.meeting) {
      var invited = new LinkedHashSet<String>();
      invited.add(r.fromPersonId);
      for (var p : r.attendeeIds) {
        if (db.find(Person.class, p).map(Person::active).orElse(false)) invited.add(p);
      }
      var guests =
          r.organIds.stream()
              .flatMap(o -> db.find(Organ.class, o).stream())
              .flatMap(o -> headOf(o).stream())
              .toList();
      var m =
          meetings.convene(
              me,
              new Meetings.Form(
                  r.hostId,
                  r.subject,
                  null,
                  location,
                  start,
                  r.minutes,
                  invited,
                  r.organIds,
                  guests,
                  r.urgent,
                  false,
                  0),
              r.id);
      return change.set("meetingId", m.id());
    }
    var a =
        agenda.insert(
            new Appointment(
                Text.id(),
                r.hostId,
                r.fromName,
                r.fromTitleFr,
                "staff",
                r.subject,
                Text.clean(location),
                start,
                r.minutes,
                Appointment.Status.scheduled,
                null,
                me.uid(),
                r.id,
                false,
                null,
                Appointment.Kind.visit,
                r.urgent,
                null,
                null,
                false,
                0));
    return change.set("appointmentId", a.id());
  }

  /** Who represents a body by default: its head, else its first contact. */
  private static List<Contact> headOf(Organ o) {
    if (o.headName() != null) {
      return List.of(new Contact(o.headName(), o.headTitle(), o.id(), o.phone()));
    }
    return o.contacts().stream()
        .limit(1)
        .map(c -> new Contact(c.name(), c.title(), o.id(), c.phone()))
        .toList();
  }

  private AudienceRequest decided(User me, AuditAction action, AudienceRequest r) {
    audit.record(me, action, r.fromName, r.subject);
    return changed(r);
  }

  private AudienceRequest changed(AudienceRequest r) {
    events.publishEvent(
        Changed.forCabinet("audiences", r.hostId, r.id)
            .or(u -> u.readsAgenda(r.hostId))
            .orPeople(Set.of(r.fromPersonId)));
    return r;
  }
}
