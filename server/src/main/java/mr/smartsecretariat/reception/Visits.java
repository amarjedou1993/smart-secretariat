package mr.smartsecretariat.reception;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.VisitorCategory;
import mr.smartsecretariat.directory.Files;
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

/** The waiting room of each office. */
@RestController
@RequestMapping("/api/visits")
@Transactional
public class Visits {
  private static final double STEP = 1000;

  private final Db db;
  private final Now now;
  private final Agenda agenda;
  private final Files files;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Visits(
      Db db,
      Now now,
      Agenda agenda,
      Files files,
      Audit audit,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.agenda = agenda;
    this.files = files;
    this.audit = audit;
    this.events = events;
  }

  public enum Status {
    waiting,
    withHost,
    done,
    left
  }

  public record Member(@NotBlank @Size(max = 200) String name, @Size(max = 200) String title) {}

  /** rank: place in the queue, lower first. ticket: the number called on the wall screen. */
  @Table("visits")
  public record Visit(
      String id,
      Office hostId,
      String visitorName,
      String organisation,
      String categoryId,
      String purpose,
      String appointmentId,
      Instant arrivedAt,
      Instant admittedAt,
      Status status,
      double rank,
      LocalDate day,
      int ticket,
      String registeredBy,
      String photo,
      List<Member> delegation,
      boolean urgent,
      String categoryDetail,
      long version) {}

  public record Form(
      @NotNull Office hostId,
      @NotBlank @Size(max = 200) String visitorName,
      @Size(max = 200) String organisation,
      @NotBlank String categoryId,
      @Size(max = 200) String categoryDetail,
      boolean urgent,
      @Size(max = 500) String purpose,
      String appointmentId,
      String photo,
      @Valid @Size(max = 50) List<Member> delegation) {}

  /** The waiting visitor to stand in front of; null for the end of the queue. */
  public record Place(String beforeId) {}

  /** Arrived in [from, to), in queue order. The reception only sees today. */
  @GetMapping
  @Transactional(readOnly = true)
  public List<Visit> range(
      @AuthenticationPrincipal User me,
      @RequestParam Office hostId,
      @RequestParam Instant from,
      @RequestParam Instant to) {
    if (me.role() == Role.reception) {
      if (from.isBefore(now.startOfToday())) from = now.startOfToday();
    } else {
      me.mustBeInCabinet(hostId);
    }
    Agenda.checkRange(from, to);
    return db.list(
        Visit.class,
        "where host_id = ? and arrived_at >= ? and arrived_at < ? order by rank, arrived_at",
        hostId,
        from,
        to);
  }

  /** The server gives the number and the place: behind the same or a higher priority. */
  @PostMapping
  public Visit register(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    me.mustReceiveFor(f.hostId());
    var category =
        db.find(VisitorCategory.class, f.categoryId())
            .orElseThrow(() -> ApiException.invalid("wrong-category"));
    if (f.appointmentId() != null) {
      var a = db.get(Appointment.class, f.appointmentId());
      if (a.hostId() != f.hostId()) throw ApiException.invalid("wrong-appointment");
    }
    db.lockName("queue:" + f.hostId());
    var today = now.today();
    var ticket =
        db.sql(
                "select coalesce(max(ticket), 0) + 1 from visits where host_id = ? and day = ?",
                f.hostId(),
                today)
            .query(Integer.class)
            .single();

    Map<String, Integer> priorities =
        db.list(VisitorCategory.class, "").stream()
            .collect(Collectors.toMap(VisitorCategory::id, VisitorCategory::priority));
    var queue = new ArrayList<>(waiting(f.hostId()));
    var place = 0;
    for (var i = 0; i < queue.size(); i++) {
      if (priorities.getOrDefault(queue.get(i).categoryId(), 0) >= category.priority()) {
        place = i + 1;
      }
    }
    var v =
        db.insert(
            new Visit(
                Text.id(),
                f.hostId(),
                f.visitorName().strip(),
                Text.clean(f.organisation()),
                f.categoryId(),
                Text.clean(f.purpose()),
                f.appointmentId(),
                now.instant(),
                null,
                Status.waiting,
                0,
                today,
                ticket,
                me.uid(),
                files.check(f.photo(), Files.Kind.visit, f.hostId()),
                f.delegation() == null ? List.of() : f.delegation(),
                f.urgent(),
                category.detail(f.categoryDetail()),
                0));
    queue.add(place, v);
    number(queue);
    audit.record(me, AuditAction.visitorRegistered, v.visitorName(), category.nameFr());
    changed(v);
    return db.get(Visit.class, v.id());
  }

  /** The order is the office's choice, not the reception's. */
  @PostMapping("/{id}/place")
  public List<Visit> move(
      @AuthenticationPrincipal User me, @PathVariable String id, @RequestBody Place body) {
    var v = db.get(Visit.class, id);
    if (!me.inCabinet(v.hostId())) throw ApiException.forbidden();
    db.lockName("queue:" + v.hostId());
    var queue = new ArrayList<>(waiting(v.hostId()));
    if (!queue.removeIf(w -> w.id().equals(id))) throw ApiException.wrongState();
    var place = queue.size();
    if (body.beforeId() != null) {
      place = queue.stream().map(Visit::id).toList().indexOf(body.beforeId());
      if (place < 0) throw ApiException.wrongState();
    }
    queue.add(place, v);
    number(queue);
    audit.record(me, AuditAction.queueReordered, v.visitorName(), null);
    changed(v);
    return waiting(v.hostId());
  }

  /** Several visitors may be inside at once (a delegation, two guests). */
  @PostMapping("/{id}/admit")
  public Visit admit(@AuthenticationPrincipal User me, @PathVariable String id) {
    receivedBy(me, id);
    var v =
        db.update(Visit.class, id)
            .whenStatus(Status.waiting)
            .set("status", Status.withHost)
            .set("admittedAt", now.instant())
            .run();
    audit.record(me, AuditAction.visitorAdmitted, v.visitorName(), null);
    changed(v);
    return v;
  }

  @PostMapping("/{id}/finish")
  public Visit finish(@AuthenticationPrincipal User me, @PathVariable String id) {
    receivedBy(me, id);
    var v =
        db.update(Visit.class, id)
            .whenStatus(Status.withHost)
            .set("status", Status.done)
            .run();
    if (v.appointmentId() != null) agenda.finished(v.appointmentId());
    changed(v);
    return v;
  }

  /** Left without being received. */
  @PostMapping("/{id}/leave")
  public Visit leave(@AuthenticationPrincipal User me, @PathVariable String id) {
    receivedBy(me, id);
    var v =
        db.update(Visit.class, id).whenStatus(Status.waiting).set("status", Status.left).run();
    changed(v);
    return v;
  }

  private void receivedBy(User me, String id) {
    var v = db.get(Visit.class, id);
    User.must(me.inCabinet(v.hostId()) || me.receivesFor(v.hostId()));
  }

  private List<Visit> waiting(Office host) {
    return db.list(
        Visit.class,
        "where host_id = ? and day = ? and status = 'waiting' order by rank, arrived_at",
        host,
        now.today());
  }

  private void number(List<Visit> queue) {
    var rank = STEP;
    for (var v : queue) {
      if (v.rank() != rank) db.update(Visit.class, v.id()).set("rank", rank).run();
      rank += STEP;
    }
  }

  private void changed(Visit v) {
    events.publishEvent(
        Changed.forCabinet("visits", v.hostId(), v.id()).or(u -> u.role() == Role.reception));
    events.publishEvent(Wall.CHANGED);
  }
}
