package mr.smartsecretariat.staff;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.time.Instant;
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
  record Row(String id, Presence status, Instant updatedAt) {}

  public record Status(@NotNull Presence status) {}

  public record Availability(boolean available) {}

  /** people: personId to status, absent when never set. offices: is its head available? */
  public record All(Map<String, Presence> people, Map<Office, Boolean> offices) {}

  @GetMapping
  @Transactional(readOnly = true)
  public All all() {
    var rows =
        db.list(Row.class, "").stream().collect(Collectors.toMap(Row::id, Row::status));
    var offices = new java.util.EnumMap<Office, Boolean>(Office.class);
    for (var o : Office.values()) offices.put(o, rows.remove(key(o)) != Presence.away);
    return new All(rows, offices);
  }

  @PutMapping("/mine")
  public void set(@AuthenticationPrincipal User me, @Valid @RequestBody Status body) {
    if (me.personId() == null) throw ApiException.forbidden();
    save(me.personId(), body.status());
  }

  /** Only the head of the office decides. */
  @PutMapping("/offices/{office}")
  public void available(
      @AuthenticationPrincipal User me,
      @PathVariable Office office,
      @RequestBody Availability body) {
    me.mustHead(office);
    save(key(office), body.available() ? Presence.office : Presence.away);
  }

  private static String key(Office o) {
    return "office:" + o;
  }

  private void save(String id, Presence p) {
    db.upsert(new Row(id, p, now.instant()), "id");
    events.publishEvent(Changed.forAll("presence", id));
  }
}
