package mr.smartsecretariat.admin;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Grant;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Permission;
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

/** Who is entrusted with the protocol events or the speeches of an office. */
@RestController
@RequestMapping("/api/grants")
@Transactional
public class Grants {
  private final Db db;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Grants(Db db, Audit audit, ApplicationEventPublisher events) {
    this.db = db;
    this.audit = audit;
    this.events = events;
  }

  @Table("grants")
  public record PersonGrant(String personId, Permission permission, Office hostId) {}

  public record Form(@NotNull Set<@NotNull @Valid Grant> grants) {}

  @GetMapping
  @Transactional(readOnly = true)
  public List<PersonGrant> all(@AuthenticationPrincipal User me) {
    me.mustBeSuperAdmin();
    return db.list(PersonGrant.class, "order by person_id, permission, host_id");
  }

  /** Replaces all the permissions of this person. They apply at their next request. */
  @PutMapping("/{personId}")
  public List<PersonGrant> save(
      @AuthenticationPrincipal User me,
      @PathVariable String personId,
      @Valid @RequestBody Form body) {
    me.mustBeSuperAdmin();
    var p = db.lock(Person.class, personId);
    if (!p.active() && !body.grants().isEmpty()) throw ApiException.invalid("wrong-person");
    db.sql("delete from grants where person_id = ?", personId).update();
    for (var g : body.grants()) db.insert(new PersonGrant(personId, g.permission(), g.hostId()));
    audit.record(
        me,
        AuditAction.permissionsChanged,
        p.fullName(),
        body.grants().stream()
            .map(g -> g.permission() + " " + g.hostId())
            .sorted()
            .collect(Collectors.joining(", ")));
    events.publishEvent(Changed.forSuperAdmins("grants", personId).orPeople(Set.of(personId)));
    return db.list(
        PersonGrant.class, "where person_id = ? order by permission, host_id", personId);
  }
}
