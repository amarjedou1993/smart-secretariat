package mr.smartsecretariat.reception;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.VisitorCategory;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.reception.SharedAgenda.Event;
import mr.smartsecretariat.reception.Speeches.Speech;
import mr.smartsecretariat.security.Account;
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

/** The bell: what changed in the agenda, and what the head hands to the secretariat. */
@RestController
@RequestMapping("/api/notices")
@Transactional
public class Notices {
  private final Db db;
  private final Now now;
  private final ApplicationEventPublisher events;

  public Notices(Db db, Now now, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.events = events;
  }

  public enum Kind {
    rescheduled,
    cancelled,
    /** "Confier au secrétariat": visitorName holds the title, link the page. */
    delegated,
    /** Someone else put an appointment in the head's agenda. */
    added,
    /** visitorName holds the event's title, note the speech's name. */
    speechAdded,
    /** The event starts soon and its speech is not there. */
    speechMissing
  }

  /** For a role (audience) or for one person (personId). urgent: with a sound. */
  @Table("notices")
  public record Notice(
      String id,
      Kind kind,
      Role audience,
      Instant createdAt,
      String visitorName,
      String categoryId,
      String appointmentId,
      Instant from,
      Instant to,
      boolean read,
      String note,
      String link,
      String personId,
      boolean urgent) {}

  public record Delegate(
      @NotBlank @Size(max = 300) String title,
      // A page of the app, never an address elsewhere.
      @NotBlank @Pattern(regexp = "/[A-Za-z0-9/_-]*") @Size(max = 200) String link,
      @Size(max = 2000) String note) {}

  /** hostId only matters to those who work for both offices. */
  @GetMapping
  @Transactional(readOnly = true)
  public List<Notice> mine(
      @AuthenticationPrincipal User me, @RequestParam(defaultValue = "minister") Office hostId) {
    var role = me.role();
    if (role.isPrincipal() || role.isDesk()) {
      return db.list(
          Notice.class, "where audience = ? order by created_at desc limit 200", role);
    }
    if (role == Role.superAdmin) {
      return db.list(
          Notice.class, "where audience = ? order by created_at desc limit 200", hostId.desk());
    }
    User.must(role == Role.reception);
    // Visitors only: not the head's words to the secretary, nor his missions and speeches.
    return db.list(
        Notice.class,
        "where audience = ? and category_id is not null order by created_at desc limit 200",
        hostId.desk());
  }

  /** Those sent to the signed-in person, not to a role. */
  @GetMapping("/personal")
  @Transactional(readOnly = true)
  public List<Notice> personal(@AuthenticationPrincipal User me) {
    return db.list(
        Notice.class,
        "where person_id = ? order by created_at desc limit 200",
        me.personId());
  }

  @PostMapping("/{id}/read")
  public void read(@AuthenticationPrincipal User me, @PathVariable String id) {
    var n = db.get(Notice.class, id);
    if (!(n.audience == null ? me.isPerson(n.personId) : n.audience == me.role())) throw ApiException.notFound();
    db.update(Notice.class, id).set("read", true).run();
    changed(n);
  }

  @PostMapping("/delegate")
  public Notice delegate(@AuthenticationPrincipal User me, @Valid @RequestBody Delegate body) {
    User.must(me.role().isPrincipal());
    return add(
        new Notice(
            Text.id(),
            Kind.delegated,
            me.role().office().desk(),
            now.instant(),
            body.title().strip(),
            null,
            null,
            null,
            null,
            false,
            Text.clean(body.note()),
            body.link(),
            null,
            false));
  }

  /**
   * After a change to an agenda. By the head: the secretariat is told of the
   * events, and of the visitors whose category asks for it. By anyone else:
   * the head is told, and the secretariat when it was not the office. Whoever
   * put the event there is told when someone else changes it.
   */
  void agendaChanged(User by, Appointment a, Kind kind, Instant from, Instant to) {
    var host = a.hostId();
    if (by.role().isPrincipal() && by.role().office() == host) {
      var tell =
          a.kind() != Appointment.Kind.visit
              || (kind != Kind.added
                  && db.find(VisitorCategory.class, a.categoryId())
                      .map(VisitorCategory::notifySecretariatOnReschedule)
                      .orElse(false));
      if (tell) add(about(a, kind, host.desk(), null, from, to));
    } else {
      add(about(a, kind, host.principal(), null, from, to));
      if (!by.inCabinet(host)) add(about(a, kind, host.desk(), null, from, to));
    }
    author(a, by).ifPresent(p -> add(about(a, kind, null, p, from, to)));
  }

  /** The person outside the office who added it, unless they are acting now. */
  private Optional<String> author(Appointment a, User by) {
    if (a.createdBy() == null) return Optional.empty();
    return db.find(Account.class, a.createdBy())
        .filter(
            c ->
                c.personId() != null
                    && c.role() != Role.superAdmin
                    && c.role().office() != a.hostId()
                    && !by.isPerson(c.personId()))
        .map(Account::personId);
  }

  private Notice about(
      Appointment a, Kind kind, Role audience, String personId, Instant from, Instant to) {
    return new Notice(
        Text.id(),
        kind,
        audience,
        now.instant(),
        a.visitorName(),
        a.categoryId(),
        a.id(),
        from,
        to,
        false,
        null,
        null,
        personId,
        a.urgent());
  }

  /** The head and the secretariat are told; urgent rings. */
  void speechAdded(User by, Event e, Speech s) {
    for (var role : List.of(e.hostId().principal(), e.hostId().desk())) {
      if (role != by.role()) add(speech(e, Kind.speechAdded, role, null, s.name(), s.urgent()));
    }
  }

  /** The secretariat and those entrusted with the speeches of this office. */
  void speechMissing(Event e) {
    add(speech(e, Kind.speechMissing, e.hostId().desk(), null, null, true));
    db.sql(
            "select g.person_id from grants g join people p on p.id = g.person_id and p.active"
                + " where g.permission = 'speeches' and g.host_id = ?",
            e.hostId())
        .query(String.class)
        .list()
        .forEach(p -> add(speech(e, Kind.speechMissing, null, p, null, true)));
  }

  private Notice speech(
      Event e, Kind kind, Role audience, String personId, String note, boolean urgent) {
    return new Notice(
        Text.id(),
        kind,
        audience,
        now.instant(),
        e.title(),
        null,
        e.meeting() ? null : e.id(),
        e.start(),
        null,
        false,
        note,
        e.meeting() ? "/meetings" : null,
        personId,
        urgent);
  }

  private Notice add(Notice n) {
    db.insert(n);
    changed(n);
    return n;
  }

  private void changed(Notice n) {
    if (n.personId != null) {
      events.publishEvent(new Changed("notices", null, n.id, u -> u.isPerson(n.personId)));
      return;
    }
    events.publishEvent(
        new Changed(
            "notices",
            n.audience.office(),
            n.id,
            u ->
                u.role() == n.audience
                    || u.role() == Role.superAdmin
                    || u.role() == Role.reception));
  }
}
