package mr.smartsecretariat.reception;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;
import mr.smartsecretariat.admin.SettingsController;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.meetings.Meetings.Invitee;
import mr.smartsecretariat.meetings.Meetings.Meeting;
import mr.smartsecretariat.reception.SharedAgenda.Event;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Permission;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * What starts soon (reminderMinutes in the settings). The server watches the
 * clock, so a reminder does not depend on the app being awake at that minute.
 */
@RestController
@Transactional
public class Reminders {
  private static final Duration SPEECH_LEAD = Duration.ofMinutes(30);

  private final Db db;
  private final Now now;
  private final SettingsController settings;
  private final Notices notices;
  private final ApplicationEventPublisher events;

  public Reminders(
      Db db,
      Now now,
      SettingsController settings,
      Notices notices,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.settings = settings;
    this.notices = notices;
    this.events = events;
  }

  /** kind is null for a meeting. */
  public record Reminder(
      String id,
      boolean meeting,
      Appointment.Kind kind,
      Office hostId,
      String title,
      String location,
      Instant start,
      int minutes,
      boolean urgent) {}

  private record Due(Event event, Set<String> people) {
    boolean concerns(User u) {
      return u.readsAgenda(event.hostId())
          || (u.personId() != null && people.contains(u.personId()))
          || (!event.meeting()
              && event.kind() != Appointment.Kind.visit
              && u.may(Permission.protocol, event.hostId()));
    }
  }

  /** What starts soon for the signed-in person. Read again at each "reminders" message. */
  @GetMapping("/api/reminders")
  @Transactional(readOnly = true)
  public List<Reminder> mine(@AuthenticationPrincipal User me) {
    return due(lead()).stream()
        .filter(d -> d.concerns(me))
        .map(Due::event)
        .sorted(Comparator.comparing(Event::start))
        .map(
            e ->
                new Reminder(
                    e.id(), e.meeting(), e.kind(), e.hostId(), e.title(), e.location(),
                    e.start(), e.minutes(), e.urgent()))
        .toList();
  }

  @Scheduled(initialDelayString = "${smartsec.watch-delay:15s}", fixedDelayString = "15s")
  public void watch() {
    for (var d : due(lead())) {
      if (first(d.event, "event")) {
        events.publishEvent(
            new Changed("reminders", d.event.hostId(), d.event.id(), d::concerns));
      }
    }
    for (var d : due(SPEECH_LEAD)) {
      if (d.event.speechWanted() && !hasSpeech(d.event) && first(d.event, "speech")) {
        notices.speechMissing(d.event);
      }
    }
    db.sql("delete from reminders_sent where start < ?", now.instant().minus(Duration.ofDays(1)))
        .update();
  }

  private Duration lead() {
    return Duration.ofMinutes(settings.get().reminderMinutes());
  }

  private List<Due> due(Duration lead) {
    var from = now.instant();
    var to = from.plus(lead);
    var out = new ArrayList<Due>();
    for (var a :
        db.list(
            Appointment.class,
            "where start > ? and start <= ? and status = 'scheduled'",
            from,
            to)) {
      out.add(new Due(Event.of(a), Set.of()));
    }
    for (var m :
        db.list(
            Meeting.class,
            "where start > ? and start <= ? and not cancelled and closed_at is null",
            from,
            to)) {
      out.add(
          new Due(
              Event.of(m),
              m.invitees().stream().map(Invitee::personId).collect(Collectors.toSet())));
    }
    return out;
  }

  private boolean hasSpeech(Event e) {
    return db.sql(
                "select count(*) from speeches where appointment_id = ? or meeting_id = ?",
                e.id(),
                e.id())
            .query(Integer.class)
            .single()
        > 0;
  }

  /** Once for each event and start time. */
  private boolean first(Event e, String what) {
    return db.sql(
                "insert into reminders_sent (event_id, what, start) values (?, ?, ?)"
                    + " on conflict do nothing",
                e.id(),
                what,
                e.start())
            .update()
        > 0;
  }
}
