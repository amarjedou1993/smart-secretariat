package mr.smartsecretariat.reception;

import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.meetings.Meetings.Meeting;
import mr.smartsecretariat.security.Account;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Permission;
import mr.smartsecretariat.security.User;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * An office's calendar as the people entrusted with its protocol or its
 * speeches see it: the events they work on, and only "busy" for the rest.
 * Whom the head receives is not their business.
 */
@RestController
public class SharedAgenda {
  private final Db db;

  public SharedAgenda(Db db) {
    this.db = db;
  }

  /** Something in the calendar a speech can be attached to: an appointment or a meeting. */
  public record Event(
      String id,
      Office hostId,
      boolean meeting,
      Appointment.Kind kind,
      String title,
      String location,
      Instant start,
      int minutes,
      boolean urgent,
      String notes,
      boolean speechWanted,
      String createdBy,
      boolean open,
      long version) {

    static Event of(Appointment a) {
      return new Event(
          a.id(), a.hostId(), false, a.kind(), a.visitorName(), a.location(), a.start(),
          a.minutes(), a.urgent(), a.notes(), a.speechWanted(), a.createdBy(),
          a.status() == Appointment.Status.scheduled, a.version());
    }

    static Event of(Meeting m) {
      return new Event(
          m.id(), m.hostId(), true, null, m.title(), m.location(), m.start(), m.minutes(),
          m.urgent(), null, m.speechWanted(), null, !m.cancelled() && m.closedAt() == null,
          m.version());
    }
  }

  /** title and all the details are null when it is not for this person: only the time is taken. */
  public record SharedEvent(
      String id,
      boolean meeting,
      Appointment.Kind kind,
      String title,
      String location,
      Instant start,
      int minutes,
      boolean urgent,
      String notes,
      boolean speechWanted,
      boolean editable,
      long version) {}

  @GetMapping("/api/calendar")
  @Transactional(readOnly = true)
  public List<SharedEvent> calendar(
      @AuthenticationPrincipal User me,
      @RequestParam Office hostId,
      @RequestParam Instant from,
      @RequestParam Instant to) {
    User.must(me.seesCalendar(hostId));
    Agenda.checkRange(from, to);
    var all = new ArrayList<Event>();
    db.list(
            Appointment.class,
            "where host_id = ? and start >= ? and start < ? and status <> 'cancelled'",
            hostId,
            from,
            to)
        .forEach(a -> all.add(Event.of(a)));
    db.list(
            Meeting.class,
            "where host_id = ? and start >= ? and start < ? and not cancelled",
            hostId,
            from,
            to)
        .forEach(m -> all.add(Event.of(m)));
    return all.stream()
        .sorted(Comparator.comparing(Event::start).thenComparing(Event::id))
        .map(e -> visible(me, e) ? shown(me, e) : busy(e))
        .toList();
  }

  private SharedEvent shown(User me, Event e) {
    return new SharedEvent(
        e.id, e.meeting, e.kind, e.title, e.location, e.start, e.minutes, e.urgent, e.notes,
        e.speechWanted, !e.meeting && e.open && mayChange(me, e.hostId, e.kind, e.createdBy),
        e.version);
  }

  private static SharedEvent busy(Event e) {
    return new SharedEvent(
        e.id, e.meeting, null, null, null, e.start, e.minutes, false, null, false, false, 0);
  }

  boolean visible(User me, Event e) {
    if (me.readsAgenda(e.hostId)) return true;
    if (!me.seesCalendar(e.hostId)) return false;
    if (!e.meeting && e.kind != Appointment.Kind.visit) return true;
    return me.may(Permission.speeches, e.hostId) && (e.speechWanted || hasSpeech(e));
  }

  private boolean hasSpeech(Event e) {
    return db.sql(
                "select count(*) from speeches where appointment_id = ? or meeting_id = ?",
                e.id,
                e.id)
            .query(Integer.class)
            .single()
        > 0;
  }

  /** An event open to this person, else 404. */
  Event find(User me, String appointmentId, String meetingId) {
    if ((appointmentId == null) == (meetingId == null)) throw ApiException.invalid("invalid");
    var e =
        appointmentId != null
            ? Event.of(db.get(Appointment.class, appointmentId))
            : Event.of(db.get(Meeting.class, meetingId));
    if (!visible(me, e)) throw ApiException.notFound();
    return e;
  }

  /** Which kinds of event this person may put in the calendar. */
  static boolean mayAdd(User me, Office host, Appointment.Kind kind) {
    return me.readsAgenda(host)
        || (kind != Appointment.Kind.visit && me.may(Permission.protocol, host));
  }

  /** The office changes everything; the others only what they added themselves. */
  boolean mayChange(User me, Office host, Appointment.Kind kind, String createdBy) {
    if (me.inCabinet(host)) return true;
    if (!mayAdd(me, host, kind) || createdBy == null) return false;
    return createdBy.equals(me.uid())
        || (me.personId() != null
            // The same person on the phone and on the web.
            && db.find(Account.class, createdBy).map(a -> me.isPerson(a.personId())).orElse(false));
  }
}
