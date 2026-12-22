package mr.smartsecretariat.reception;

import java.time.Instant;
import java.util.List;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.User;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * All the lobby's screen receives. Visitors are only numbers: their names
 * never leave the server for a screen anyone can read.
 */
@RestController
public class Wall {
  static final Changed CHANGED = new Changed("wall", null, null, Wall::shownTo);

  private final Db db;
  private final Now now;

  public Wall(Db db, Now now) {
    this.db = db;
    this.now = now;
  }

  public record Visitor(
      Office hostId,
      String id,
      int ticket,
      Visits.Status status,
      double rank,
      Instant admittedAt) {}

  /** Only the appointments the secretariat chose to show (onWall). */
  public record Event(
      Office hostId,
      String id,
      String visitorName,
      String organisation,
      String subject,
      Instant start,
      int minutes) {}

  public record Head(
      Office hostId, String fullName, String titleFr, String titleAr, String photoUrl) {}

  public record Board(List<Visitor> visits, List<Event> programme, List<Head> heads) {}

  private static boolean shownTo(User u) {
    return !u.role().isStaff() || u.role() == Role.secretaryGeneral;
  }

  @GetMapping("/api/wall")
  @Transactional(readOnly = true)
  public Board board(@AuthenticationPrincipal User me) {
    User.must(shownTo(me));
    var visits =
        db
            .list(
                Visits.Visit.class,
                "where day = ? and status in ('waiting', 'withHost') order by rank, arrived_at",
                now.today())
            .stream()
            .map(
                v ->
                    new Visitor(
                        v.hostId(), v.id(), v.ticket(), v.status(), v.rank(), v.admittedAt()))
            .toList();
    var programme =
        db
            .list(
                Appointment.class,
                "where on_wall and status = 'scheduled' and start >= ? and start < ? order by start",
                now.startOfToday(),
                now.endOfToday())
            .stream()
            .map(
                a ->
                    new Event(
                        a.hostId(),
                        a.id(),
                        a.visitorName(),
                        a.organisation(),
                        a.subject(),
                        a.start(),
                        a.minutes()))
            .toList();
    var heads =
        db.list(Person.class, "where active and role in ('minister', 'secretaryGeneral')").stream()
            .map(
                p ->
                    new Head(
                        p.role().office(),
                        p.fullName(),
                        p.titleFr(),
                        p.titleAr(),
                        p.photoUrl()))
            .toList();
    return new Board(visits, programme, heads);
  }
}
