package mr.smartsecretariat.staff;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.time.Duration;
import java.time.Instant;
import java.util.EnumMap;
import java.util.Map;
import java.util.stream.Collectors;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Where each person is, and whether each head of office is available. */
@RestController
@RequestMapping("/api/presence")
@Transactional
public class PresenceController {
  private final Db db;
  private final Now now;
  private final ApplicationEventPublisher events;

  public PresenceController(Db db, Now now, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.events = events;
  }

  public enum Presence {
    office,
    meeting,
    away
  }

  /** id: a person, or an office ("office:minister") for its head's switch. */
  @Table("presence")
  record Row(String id, Presence status, Instant updatedAt, Instant until) {}

  public record Status(@NotNull Presence status) {}

  /** "Ne pas déranger" is available: false; until (at most a day) ends it by itself. */
  public record Availability(boolean available, Instant until) {}

  /** people: personId to status, absent when never set. offices: is its head available? until: when not. */
  public record All(Map<String, Presence> people, Map<Office, Boolean> offices, Map<Office, Instant> until) {}

  @GetMapping
  @Transactional(readOnly = true)
  public All all() {
    var rows =
        db.list(Row.class, "where until is null or until > ?", now.instant()).stream()
            .collect(Collectors.toMap(Row::id, r -> r));
    var offices = new EnumMap<Office, Boolean>(Office.class);
    var until = new EnumMap<Office, Instant>(Office.class);
    for (var o : Office.values()) {
      var r = rows.remove(key(o));
      offices.put(o, r == null || r.status != Presence.away);
      if (r != null && r.until != null) until.put(o, r.until);
    }
    var people =
        rows.values().stream().collect(Collectors.toMap(Row::id, Row::status));
    return new All(people, offices, until);
  }

  @PutMapping("/mine")
  public void set(@AuthenticationPrincipal User me, @Valid @RequestBody Status body) {
    if (me.personId() == null) throw ApiException.forbidden();
    save(me.personId(), body.status(), null);
  }

  /** Only the head of the office decides. */
  @PutMapping("/offices/{office}")
  public void available(
      @AuthenticationPrincipal User me,
      @PathVariable Office office,
      @RequestBody Availability body) {
    me.mustHead(office);
    var until = body.available() ? null : body.until();
    var at = now.instant();
    if (until != null && !(until.isAfter(at) && until.isBefore(at.plus(Duration.ofDays(1))))) {
      throw ApiException.invalid("invalid");
    }
    save(key(office), body.available() ? Presence.office : Presence.away, until);
  }

  /** The time is up: every screen is told. */
  @Scheduled(initialDelayString = "${smartsec.watch-delay:15s}", fixedDelayString = "15s")
  public void watch() {
    db.sql("delete from presence where until <= ? returning id", now.instant())
        .query(String.class)
        .list()
        .forEach(id -> events.publishEvent(Changed.forAll("presence", id)));
  }

  private static String key(Office o) {
    return "office:" + o;
  }

  private void save(String id, Presence p, Instant until) {
    db.upsert(new Row(id, p, now.instant(), until), "id");
    events.publishEvent(Changed.forAll("presence", id));
  }
}
