package mr.smartsecretariat.admin;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Device;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.Sessions;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** The office tablets and phones: which are on, and removing a lost one. */
@RestController
@RequestMapping("/api/devices")
@Transactional
public class Devices {
  private final Db db;
  private final Now now;
  private final Sessions sessions;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Devices(
      Db db, Now now, Sessions sessions, Audit audit, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.sessions = sessions;
    this.audit = audit;
    this.events = events;
  }

  public record View(
      String id,
      String uid,
      String name,
      Role role,
      String personId,
      String version,
      String platform,
      String locale,
      Instant enrolledAt,
      Instant lastSeen) {}

  public record Heartbeat(
      @Size(max = 40) String version, @Size(max = 40) String platform, @Size(max = 10) String locale) {}

  @GetMapping
  @Transactional(readOnly = true)
  public List<View> all(@AuthenticationPrincipal User me) {
    me.mustBeSuperAdmin();
    return db.sql(
            """
            select d.*, a.role, a.person_id from devices d
            join accounts a on a.id = d.account_id order by d.name
            """)
        .query(
            (rs, n) ->
                new View(
                    rs.getString("id"),
                    rs.getString("account_id"),
                    rs.getString("name"),
                    Role.valueOf(rs.getString("role")),
                    rs.getString("person_id"),
                    rs.getString("version"),
                    rs.getString("platform"),
                    rs.getString("locale"),
                    rs.getTimestamp("enrolled_at").toInstant(),
                    rs.getTimestamp("last_seen").toInstant()))
        .list();
  }

  /** Every minute from an open app. Ignored from a browser. */
  @PostMapping("/heartbeat")
  public void heartbeat(@AuthenticationPrincipal User me, @Valid @RequestBody Heartbeat body) {
    if (me.deviceId() == null) return;
    db.update(Device.class, me.deviceId())
        .set("version", body.version())
        .set("platform", body.platform())
        .set("locale", body.locale())
        .set("lastSeen", now.instant())
        .run();
    events.publishEvent(Changed.forSuperAdmins("devices", me.deviceId()));
  }

  /** Lost or replaced: signs it out at once; it needs a new code to come back. */
  @DeleteMapping("/{id}")
  public void remove(@AuthenticationPrincipal User me, @PathVariable String id) {
    me.mustBeSuperAdmin();
    var d = db.get(Device.class, id);
    sessions.endOfDevice(id);
    db.sql("delete from devices where id = ?", id).update();
    audit.record(me, AuditAction.deviceRemoved, d.name(), null);
    events.publishEvent(Changed.forSuperAdmins("devices", id));
  }
}
