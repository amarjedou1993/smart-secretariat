package mr.smartsecretariat.reception;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.VisitorCategory;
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
    added
  }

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
      String link) {}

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
    // The head's private words to the secretary are not for the reception.
    return db.list(
        Notice.class,
        "where audience = ? and kind <> 'delegated' order by created_at desc limit 200",
        hostId.desk());
  }

  @PostMapping("/{id}/read")
  public void read(@AuthenticationPrincipal User me, @PathVariable String id) {
    var n = db.get(Notice.class, id);
    if (n.audience != me.role()) throw ApiException.notFound();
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
            body.link()));
  }

  /**
   * After a change to an agenda. By the head: the secretariat is told, for
   * the categories that ask for it. By anyone else: the head is told.
   */
  void agendaChanged(User by, Appointment a, Kind kind, Instant from, Instant to) {
    Role audience;
    if (by.role().isPrincipal() && by.role().office() == a.hostId()) {
      var tell =
          db.find(VisitorCategory.class, a.categoryId())
              .map(VisitorCategory::notifySecretariatOnReschedule)
              .orElse(false);
      if (!tell || kind == Kind.added) return;
      audience = a.hostId().desk();
    } else {
      audience = a.hostId().principal();
    }
    add(
        new Notice(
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
            null));
  }

  private Notice add(Notice n) {
    db.insert(n);
    changed(n);
    return n;
  }

  private void changed(Notice n) {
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
