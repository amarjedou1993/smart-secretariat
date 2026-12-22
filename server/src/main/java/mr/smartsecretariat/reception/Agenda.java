package mr.smartsecretariat.reception;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.VisitorCategory;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.reception.Appointment.Kind;
import mr.smartsecretariat.reception.Appointment.Status;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** The agenda of each office. */
@RestController
@RequestMapping("/api/appointments")
@Transactional
public class Agenda {
  private static final Duration LONGEST_RANGE = Duration.ofDays(400);

  private final Db db;
  private final Now now;
  private final SharedAgenda calendar;
  private final Notices notices;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Agenda(
      Db db,
      Now now,
      SharedAgenda calendar,
      Notices notices,
      Audit audit,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.calendar = calendar;
    this.notices = notices;
    this.audit = audit;
    this.events = events;
  }

  /**
   * hostId counts at creation only; version at modification only. A visit needs a categoryId;
   * any other kind is an event, and visitorName its title. Only the office decides onWall.
   */
  public record Form(
      @NotNull Office hostId,
      @NotBlank @Size(max = 200) String visitorName,
      @Size(max = 200) String organisation,
      @Size(max = 64) String categoryId,
      @Size(max = 200) String categoryDetail,
      @NotNull Kind kind,
      boolean urgent,
      @Size(max = 500) String subject,
      @Size(max = 200) String location,
      @NotNull Instant start,
      @Min(5) @Max(1440) int minutes,
      @Size(max = 5000) String notes,
      boolean speechWanted,
      boolean onWall,
      long version) {}

  public record Series(
      @NotNull @Valid Form appointment, @NotEmpty @Size(max = 60) List<@NotNull Instant> starts) {}

  public record Move(@NotNull Instant start, long version) {}

  /** What an action applies to: this one, or it and every later one of its series. */
  public enum Scope {
    one,
    later
  }

  /** Starting in [from, to), sorted. The reception only sees today. */
  @GetMapping
  @Transactional(readOnly = true)
  public List<Appointment> range(
      @AuthenticationPrincipal User me,
      @RequestParam Office hostId,
      @RequestParam Instant from,
      @RequestParam Instant to) {
    if (me.role() == Role.reception) {
      if (from.isBefore(now.startOfToday())) from = now.startOfToday();
      if (to.isAfter(now.endOfToday())) to = now.endOfToday();
    } else {
      User.must(me.readsAgenda(hostId));
    }
    checkRange(from, to);
    return db.list(
        Appointment.class,
        "where host_id = ? and start >= ? and start < ? order by start, id",
        hostId,
        from,
        to);
  }

  static void checkRange(Instant from, Instant to) {
    if (Duration.between(from, to).compareTo(LONGEST_RANGE) > 0) {
      throw ApiException.invalid("range-too-long");
    }
  }

  @PostMapping
  public Appointment add(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    User.must(SharedAgenda.mayAdd(me, f.hostId(), f.kind()));
    var a = insert(me, f, f.start(), null);
    audit.record(me, AuditAction.appointmentSaved, a.visitorName(), null);
    notices.agendaChanged(me, a, Notices.Kind.added, a.start(), null);
    return a;
  }

  /** The same appointment at each of these times. */
  @PostMapping("/series")
  public List<Appointment> addSeries(
      @AuthenticationPrincipal User me, @Valid @RequestBody Series s) {
    var f = s.appointment();
    User.must(SharedAgenda.mayAdd(me, f.hostId(), f.kind()));
    var seriesId = Text.id();
    var all = new ArrayList<Appointment>();
    for (var start : s.starts().stream().distinct().sorted().toList()) {
      all.add(insert(me, f, start, seriesId));
    }
    audit.record(
        me, AuditAction.appointmentSaved, f.visitorName().strip() + " ×" + all.size(), null);
    notices.agendaChanged(me, all.getFirst(), Notices.Kind.added, all.getFirst().start(), null);
    return all;
  }

  private Appointment insert(User me, Form f, Instant start, String seriesId) {
    var category = category(f);
    return insert(
        new Appointment(
            Text.id(),
            f.hostId(),
            f.visitorName().strip(),
            Text.clean(f.organisation()),
            category.id,
            Text.clean(f.subject()),
            Text.clean(f.location()),
            start,
            f.minutes(),
            Status.scheduled,
            null,
            me.uid(),
            null,
            f.onWall() && me.inCabinet(f.hostId()),
            seriesId,
            f.kind(),
            f.urgent(),
            category.detail,
            Text.clean(f.notes()),
            f.speechWanted(),
            0));
  }

  private record Category(String id, String detail) {}

  private Category category(Form f) {
    if (f.kind() != Kind.visit) return new Category(null, null);
    var id = Text.clean(f.categoryId());
    if (id == null) throw ApiException.invalid("wrong-category");
    return new Category(
        id,
        db.find(VisitorCategory.class, id).map(c -> c.detail(f.categoryDetail())).orElse(null));
  }

  /** Also used when an audience request is accepted. */
  public Appointment insert(Appointment a) {
    db.insert(a);
    changed(a);
    return a;
  }

  /** With scope=later, the details (not the time) also apply to the rest of the series. */
  @PutMapping("/{id}")
  public Appointment save(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @RequestParam(defaultValue = "one") Scope scope,
      @Valid @RequestBody Form f) {
    var before = mine(me, id);
    if (before.status() != Status.scheduled) throw ApiException.wrongState();
    User.must(SharedAgenda.mayAdd(me, before.hostId(), f.kind()));
    var onWall = me.inCabinet(before.hostId()) ? f.onWall() : before.onWall();
    var moved = !before.start().equals(f.start());
    var a =
        details(id, f, onWall)
            .ifVersion(f.version())
            .set("start", f.start())
            .set("rescheduledFrom", moved ? before.start() : before.rescheduledFrom())
            .run();
    if (scope == Scope.later) {
      for (var s : laterOf(before)) if (!s.id().equals(id)) changed(details(s.id(), f, onWall).run());
    }
    audit.record(me, AuditAction.appointmentSaved, a.visitorName(), null);
    if (moved) {
      notices.agendaChanged(me, a, Notices.Kind.rescheduled, before.start(), a.start());
    }
    changed(a);
    return a;
  }

  private Db.Change<Appointment> details(String id, Form f, boolean onWall) {
    var category = category(f);
    return db.update(Appointment.class, id)
        .set("visitorName", f.visitorName().strip())
        .set("organisation", Text.clean(f.organisation()))
        .set("categoryId", category.id)
        .set("categoryDetail", category.detail)
        .set("kind", f.kind())
        .set("urgent", f.urgent())
        .set("notes", Text.clean(f.notes()))
        .set("speechWanted", f.speechWanted())
        .set("subject", Text.clean(f.subject()))
        .set("location", Text.clean(f.location()))
        .set("minutes", f.minutes())
        .set("onWall", onWall);
  }

  @PostMapping("/{id}/reschedule")
  public Appointment reschedule(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Move body) {
    var before = mine(me, id);
    if (before.status() != Status.scheduled) throw ApiException.wrongState();
    var a =
        db.update(Appointment.class, id)
            .ifVersion(body.version())
            .set("start", body.start())
            .set("rescheduledFrom", before.start())
            .run();
    audit.record(me, AuditAction.appointmentMoved, a.visitorName(), null);
    notices.agendaChanged(me, a, Notices.Kind.rescheduled, before.start(), a.start());
    changed(a);
    return a;
  }

  /** Returns what was cancelled, so that it can be undone. */
  @PostMapping("/{id}/cancel")
  public List<Appointment> cancel(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @RequestParam(defaultValue = "one") Scope scope) {
    var a = mine(me, id);
    if (a.status() != Status.scheduled) throw ApiException.wrongState();
    var out = new ArrayList<Appointment>();
    for (var s : scope == Scope.later ? laterOf(a) : List.of(a)) {
      db.update(Appointment.class, s.id())
          .whenStatus(Status.scheduled)
          .set("status", Status.cancelled)
          .tryRun()
          .ifPresent(out::add);
    }
    out.forEach(this::changed);
    audit.record(
        me,
        AuditAction.appointmentCancelled,
        a.visitorName() + (out.size() > 1 ? " ×" + out.size() : ""),
        null);
    notices.agendaChanged(me, a, Notices.Kind.cancelled, a.start(), null);
    return out;
  }

  @PostMapping("/{id}/restore")
  public Appointment restore(@AuthenticationPrincipal User me, @PathVariable String id) {
    mine(me, id);
    var a =
        db.update(Appointment.class, id)
            .whenStatus(Status.cancelled)
            .set("status", Status.scheduled)
            .run();
    audit.record(me, AuditAction.appointmentRestored, a.visitorName(), null);
    changed(a);
    return a;
  }

  /** The office marks it done, for an appointment without a visit at the desk. */
  @PostMapping("/{id}/done")
  public Appointment done(@AuthenticationPrincipal User me, @PathVariable String id) {
    mine(me, id);
    var a =
        db.update(Appointment.class, id)
            .whenStatus(Status.scheduled)
            .set("status", Status.done)
            .run();
    changed(a);
    return a;
  }

  /** The visitor has been received. */
  void finished(String id) {
    db.update(Appointment.class, id)
        .whenStatus(Status.scheduled)
        .set("status", Status.done)
        .tryRun()
        .ifPresent(this::changed);
  }

  private List<Appointment> laterOf(Appointment a) {
    if (a.seriesId() == null) return List.of(a);
    return db.list(
        Appointment.class,
        "where series_id = ? and host_id = ? and start >= ? and status = 'scheduled' order by start",
        a.seriesId(),
        a.hostId(),
        a.start());
  }

  private Appointment mine(User me, String id) {
    var a = db.get(Appointment.class, id);
    if (!calendar.visible(me, SharedAgenda.Event.of(a))) throw ApiException.notFound();
    User.must(calendar.mayChange(me, a.hostId(), a.kind(), a.createdBy()));
    return a;
  }

  private void changed(Appointment a) {
    events.publishEvent(
        Changed.forCabinet("appointments", a.hostId(), a.id())
            .or(u -> u.role() == Role.reception || u.seesCalendar(a.hostId())));
    events.publishEvent(Wall.CHANGED);
  }
}
