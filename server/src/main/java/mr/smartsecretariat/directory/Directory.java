package mr.smartsecretariat.directory;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.Sessions;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** The staff directory, its categories, new portraits, and the bodies under supervision. */
@RestController
@RequestMapping("/api")
@Transactional
public class Directory {
  private static final String KEY = "[A-Za-z0-9_-]{1,64}";

  private final Db db;
  private final Now now;
  private final Files files;
  private final Sessions sessions;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Directory(
      Db db,
      Now now,
      Files files,
      Sessions sessions,
      Audit audit,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.files = files;
    this.sessions = sessions;
    this.audit = audit;
    this.events = events;
  }

  @Table("staff_categories")
  public record StaffCategory(
      String id,
      @NotBlank @Size(max = 200) String nameFr,
      @NotBlank @Size(max = 200) String nameAr,
      int order) {}

  @Table("directorates")
  public record Directorate(
      String id,
      @NotBlank @Size(max = 200) String nameFr,
      @NotBlank @Size(max = 200) String nameAr,
      int order,
      @NotNull @Valid @Size(max = 50) List<Service> services,
      @NotNull @Valid @Size(max = 100) List<Post> posts,
      boolean arToCheck) {}

  /** A service of a directorate. */
  public record Service(
      @NotBlank @Size(max = 200) String nameFr, @NotBlank @Size(max = 200) String nameAr) {}

  /** A post of the official organigramme; seats: how many people the text gives it. */
  public record Post(
      @NotBlank @Pattern(regexp = KEY) String id,
      @NotBlank @Size(max = 200) String titleFr,
      @NotBlank @Size(max = 200) String titleAr,
      @NotBlank @Size(max = 64) String categoryId,
      @Min(1) @Max(1000) int seats) {}

  public enum AlertStyle {
    standard,
    priority,
    special
  }

  /**
   * Decides how the head of the office is alerted, and the visitor's first place in the queue.
   * needsDetail: the secretary types who the visitor is ("Autre").
   */
  @Table("visitor_categories")
  public record VisitorCategory(
      String id,
      @NotBlank @Size(max = 200) String nameFr,
      @NotBlank @Size(max = 200) String nameAr,
      @Min(1) @Max(5) int priority,
      @NotNull AlertStyle alert,
      @NotBlank @Size(max = 40) String sound,
      boolean bypassDoNotDisturb,
      boolean notifySecretariatOnReschedule,
      boolean needsDetail) {
    /** What was typed for "Autre"; nothing for the other categories. */
    public String detail(String typed) {
      if (!needsDetail) return null;
      if (Text.clean(typed) == null) throw ApiException.invalid("detail-needed");
      return Text.clean(typed);
    }
  }

  public record PersonForm(
      @NotBlank @Size(max = 200) String fullName,
      @NotBlank @Size(max = 200) String titleFr,
      @NotBlank @Size(max = 200) String titleAr,
      @NotBlank String categoryId,
      @NotNull Role role,
      String directorateId,
      String postId,
      Office attachedTo,
      String photoUrl,
      @Size(max = 100) String office,
      @Size(max = 40) String extension,
      boolean canBeSummoned,
      long version) {}

  public record Active(boolean active) {}

  @Table("photo_requests")
  public record PhotoRequest(
      String personId, String personName, String photo, Instant requestedAt) {}

  public record NewPhoto(@NotBlank String photo) {}

  /** Someone from outside the ministry. */
  public record Contact(
      @NotBlank @Size(max = 200) String name,
      @Size(max = 200) String title,
      String organId,
      @Size(max = 40) String phone) {}

  @Table("organs")
  public record Organ(
      String id,
      @NotBlank @Size(max = 200) String nameFr,
      @NotBlank @Size(max = 200) String nameAr,
      @Size(max = 40) String shortName,
      @Size(max = 200) String headName,
      @Size(max = 200) String headTitle,
      @Size(max = 40) String phone,
      @NotNull @Valid @Size(max = 50) List<Contact> contacts,
      boolean active,
      long version) {}

  // ---- People ---------------------------------------------------------------

  @GetMapping("/people")
  @Transactional(readOnly = true)
  public List<Person> people(
      @AuthenticationPrincipal User me,
      @RequestParam(defaultValue = "false") boolean includeInactive) {
    if (includeInactive) me.mustManageDirectory();
    return db.list(
        Person.class, (includeInactive ? "" : "where active ") + "order by full_name");
  }

  @PostMapping("/people")
  public Person addPerson(@AuthenticationPrincipal User me, @Valid @RequestBody PersonForm f) {
    me.mustManageDirectory();
    var post = Text.clean(f.postId());
    if (post != null && !hasSeat(post, null)) throw taken();
    var p =
        db.insert(
            new Person(
                Text.id(),
                f.fullName().strip(),
                f.titleFr().strip(),
                f.titleAr().strip(),
                f.categoryId(),
                f.role(),
                Text.clean(f.directorateId()),
                post,
                f.attachedTo(),
                files.check(f.photoUrl(), Files.Kind.portrait, null),
                Text.clean(f.office()),
                Text.clean(f.extension()),
                f.canBeSummoned(),
                true,
                0));
    return saved(me, p);
  }

  @PutMapping("/people/{id}")
  public Person savePerson(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody PersonForm f) {
    me.mustManageDirectory();
    var before = db.get(Person.class, id);
    var post = Text.clean(f.postId());
    if (post != null && !post.equals(before.postId()) && before.active() && !hasSeat(post, id)) {
      throw taken();
    }
    var photo =
        f.photoUrl() != null && f.photoUrl().equals(before.photoUrl())
            ? before.photoUrl()
            : files.check(f.photoUrl(), Files.Kind.portrait, null);
    var p =
        db.update(Person.class, id)
            .ifVersion(f.version())
            .set("fullName", f.fullName().strip())
            .set("titleFr", f.titleFr().strip())
            .set("titleAr", f.titleAr().strip())
            .set("categoryId", f.categoryId())
            .set("role", f.role())
            .set("directorateId", Text.clean(f.directorateId()))
            .set("postId", post)
            .set("attachedTo", f.attachedTo())
            .set("photoUrl", photo)
            .set("office", Text.clean(f.office()))
            .set("extension", Text.clean(f.extension()))
            .set("canBeSummoned", f.canBeSummoned())
            .run();
    return saved(me, p);
  }

  /**
   * Whether the official post still has room, not counting this person. It stays locked until the
   * end of the transaction: two people never take the last seat together.
   */
  private boolean hasSeat(String post, String personId) {
    db.lockName("post:" + post);
    var seats =
        db.sql(
                "select (p ->> 'seats')::int from directorates, jsonb_array_elements(posts) p"
                    + " where p ->> 'id' = ?",
                post)
            .query(Integer.class)
            .optional()
            .orElseThrow(() -> ApiException.invalid("wrong-post"));
    var held =
        db.sql(
                "select count(*) from people where active and post_id = ? and id is distinct from ?",
                post,
                personId)
            .query(Integer.class)
            .single();
    return held < seats;
  }

  private boolean stillFree(Person p) {
    try {
      return hasSeat(p.postId(), p.id());
    } catch (ApiException gone) {
      return false;
    }
  }

  private static ApiException taken() {
    return new ApiException(HttpStatus.CONFLICT, "conflict");
  }

  private Person saved(User me, Person p) {
    audit.record(me, AuditAction.personSaved, p.fullName(), null);
    changed("people", p.id());
    return p;
  }

  /** Archiving someone also closes their access, so only the super-admin archives a head of office. */
  @PutMapping("/people/{id}/active")
  public Person setActive(
      @AuthenticationPrincipal User me, @PathVariable String id, @RequestBody Active body) {
    me.mustManageDirectory();
    var before = db.get(Person.class, id);
    var hasPower =
        db.sql(
                "select count(*) from accounts where person_id = ?"
                    + " and role in ('minister', 'secretaryGeneral', 'superAdmin')",
                id)
            .query(Integer.class)
            .single();
    if (before.role().isPrincipal() || hasPower > 0) me.mustBeSuperAdmin();
    var change = db.update(Person.class, id).set("active", body.active());
    // Whoever comes back finds their post again, unless someone else holds it now.
    if (body.active() && !before.active() && before.postId() != null && !stillFree(before)) {
      change.set("postId", null);
    }
    var p = change.run();
    if (!body.active()) sessions.endOfPerson(id);
    audit.record(
        me,
        AuditAction.personArchived,
        p.fullName(),
        body.active() ? "restored" : null);
    changed("people", id);
    return p;
  }

  // ---- Lists the super-admin and the secretariat maintain ----------------------

  @GetMapping("/staff-categories")
  @Transactional(readOnly = true)
  public List<StaffCategory> staffCategories() {
    return db.list(StaffCategory.class, "order by \"order\"");
  }

  @PutMapping("/staff-categories/{id:" + KEY + "}")
  public StaffCategory saveStaffCategory(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @Valid @RequestBody StaffCategory c) {
    me.mustManageDirectory();
    var saved =
        db.upsert(new StaffCategory(id, c.nameFr().strip(), c.nameAr().strip(), c.order()), "id");
    return listSaved(me, "staffCategories", id, c.nameFr(), saved);
  }

  /** Refused (409 conflict) while someone is in it. */
  @DeleteMapping("/staff-categories/{id}")
  public void deleteStaffCategory(@AuthenticationPrincipal User me, @PathVariable String id) {
    me.mustManageDirectory();
    db.sql("delete from staff_categories where id = ?", id).update();
    listSaved(me, "staffCategories", id, id, null);
  }

  @GetMapping("/directorates")
  @Transactional(readOnly = true)
  public List<Directorate> directorates() {
    return db.list(Directorate.class, "order by \"order\", name_fr");
  }

  @PutMapping("/directorates/{id:" + KEY + "}")
  public Directorate saveDirectorate(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Directorate d) {
    me.mustManageDirectory();
    var saved =
        db.upsert(
            new Directorate(
                id,
                d.nameFr().strip(),
                d.nameAr().strip(),
                d.order(),
                d.services(),
                d.posts(),
                d.arToCheck()),
            "id");
    return listSaved(me, "directorates", id, d.nameFr(), saved);
  }

  @GetMapping("/visitor-categories")
  @Transactional(readOnly = true)
  public List<VisitorCategory> visitorCategories() {
    return db.list(VisitorCategory.class, "order by priority desc, name_fr");
  }

  @PutMapping("/visitor-categories/{id:" + KEY + "}")
  public VisitorCategory saveVisitorCategory(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @Valid @RequestBody VisitorCategory c) {
    me.mustBeSuperAdmin();
    var saved =
        db.upsert(
            new VisitorCategory(
                id,
                c.nameFr().strip(),
                c.nameAr().strip(),
                c.priority(),
                c.alert(),
                c.sound(),
                c.bypassDoNotDisturb(),
                c.notifySecretariatOnReschedule(),
                c.needsDetail()),
            "id");
    return listSaved(me, "visitorCategories", id, c.nameFr(), saved);
  }

  @DeleteMapping("/visitor-categories/{id}")
  public void deleteVisitorCategory(@AuthenticationPrincipal User me, @PathVariable String id) {
    me.mustBeSuperAdmin();
    db.sql("delete from visitor_categories where id = ?", id).update();
    listSaved(me, "visitorCategories", id, id, null);
  }

  private <T> T listSaved(User me, String topic, String id, String name, T value) {
    audit.record(me, AuditAction.categorySaved, name, value == null ? "deleted" : null);
    changed(topic, id);
    return value;
  }

  // ---- New portraits, approved by the secretariat -------------------------------

  @GetMapping("/photo-requests")
  @Transactional(readOnly = true)
  public List<PhotoRequest> photoRequests(@AuthenticationPrincipal User me) {
    me.mustManageDirectory();
    return db.list(PhotoRequest.class, "order by requested_at");
  }

  /** An empty list or one request: the signed-in person's own. */
  @GetMapping("/photo-requests/mine")
  @Transactional(readOnly = true)
  public List<PhotoRequest> myPhotoRequest(@AuthenticationPrincipal User me) {
    return db.list(PhotoRequest.class, "where person_id = ?", me.personId());
  }

  @PutMapping("/photo-requests/mine")
  public PhotoRequest submitPhoto(
      @AuthenticationPrincipal User me, @Valid @RequestBody NewPhoto body) {
    if (me.personId() == null) throw ApiException.forbidden();
    var p = db.get(Person.class, me.personId());
    var photo = files.check(body.photo(), Files.Kind.portrait, null);
    var r = db.upsert(new PhotoRequest(p.id(), p.fullName(), photo, now.instant()), "personId");
    photoChanged(p.id());
    return r;
  }

  @PostMapping("/photo-requests/{personId}/approve")
  public Person approvePhoto(@AuthenticationPrincipal User me, @PathVariable String personId) {
    me.mustManageDirectory();
    var r = takePhotoRequest(personId);
    var p = db.update(Person.class, personId).set("photoUrl", r.photo()).run();
    audit.record(me, AuditAction.photoApproved, p.fullName(), null);
    photoChanged(personId);
    changed("people", personId);
    return p;
  }

  /** Refused by the secretariat, or withdrawn by the person. */
  @DeleteMapping("/photo-requests/{personId}")
  public void rejectPhoto(@AuthenticationPrincipal User me, @PathVariable String personId) {
    if (!me.isPerson(personId)) me.mustManageDirectory();
    var r = takePhotoRequest(personId);
    if (!me.isPerson(personId)) audit.record(me, AuditAction.photoRejected, r.personName(), null);
    photoChanged(personId);
  }

  private PhotoRequest takePhotoRequest(String personId) {
    var r =
        db.first(PhotoRequest.class, "where person_id = ? for update", personId)
            .orElseThrow(ApiException::notFound);
    db.sql("delete from photo_requests where person_id = ?", personId).update();
    return r;
  }

  private void photoChanged(String personId) {
    events.publishEvent(
        new Changed(
            "photoRequests",
            null,
            personId,
            u -> u.role().managesDirectory() || u.isPerson(personId)));
  }

  // ---- Bodies under supervision ------------------------------------------------

  @GetMapping("/organs")
  @Transactional(readOnly = true)
  public List<Organ> organs() {
    return db.list(Organ.class, "order by name_fr");
  }

  @PostMapping("/organs")
  public Organ addOrgan(@AuthenticationPrincipal User me, @Valid @RequestBody Organ o) {
    me.mustManageDirectory();
    return organSaved(
        me,
        db.insert(
            new Organ(
                Text.id(),
                o.nameFr().strip(),
                o.nameAr().strip(),
                Text.clean(o.shortName()),
                Text.clean(o.headName()),
                Text.clean(o.headTitle()),
                Text.clean(o.phone()),
                o.contacts(),
                o.active(),
                0)));
  }

  @PutMapping("/organs/{id}")
  public Organ saveOrgan(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Organ o) {
    me.mustManageDirectory();
    return organSaved(
        me,
        db.update(Organ.class, id)
            .ifVersion(o.version())
            .set("nameFr", o.nameFr().strip())
            .set("nameAr", o.nameAr().strip())
            .set("shortName", Text.clean(o.shortName()))
            .set("headName", Text.clean(o.headName()))
            .set("headTitle", Text.clean(o.headTitle()))
            .set("phone", Text.clean(o.phone()))
            .set("contacts", o.contacts())
            .set("active", o.active())
            .run());
  }

  private Organ organSaved(User me, Organ o) {
    audit.record(me, AuditAction.organSaved, o.nameFr(), null);
    changed("organs", o.id());
    return o;
  }

  private void changed(String topic, String id) {
    // The lobby's TV shows the heads' portraits.
    events.publishEvent(
        topic.equals("people") ? new Changed(topic, null, id, u -> true) : Changed.forAll(topic, id));
  }
}
