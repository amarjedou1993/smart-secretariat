package mr.smartsecretariat.folders;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.Directorate;
import mr.smartsecretariat.directory.Files;
import mr.smartsecretariat.folders.SignFolder.Priority;
import mr.smartsecretariat.folders.SignFolder.Status;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** "Courrier à signer": where each paper parapheur is. */
@RestController
@RequestMapping("/api/folders")
@Transactional
public class Folders {
  private final Db db;
  private final Now now;
  private final Files files;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Folders(Db db, Now now, Files files, Audit audit, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.files = files;
    this.audit = audit;
    this.events = events;
  }

  public record Form(
      @NotNull Office hostId,
      @NotBlank @Size(max = 500) String subject,
      @NotBlank String fromDirectorateId,
      @NotNull Priority priority,
      Instant dueAt,
      String photo,
      @Size(max = 2000) String note,
      long version) {}

  /** action: a folder… action of the audit log. */
  @Table("folder_steps")
  public record Step(Instant at, AuditAction action, String actorName, String detail) {}

  public record Remark(@Size(max = 2000) String remark) {}

  /** The office's folders and, for the SG, those sent on to the Minister. Handed back: 30 days. */
  @GetMapping
  @Transactional(readOnly = true)
  public List<SignFolder> office(@AuthenticationPrincipal User me, @RequestParam Office hostId) {
    me.mustBeInCabinet(hostId);
    return db.list(
        SignFolder.class,
        """
        where (host_id = ? or (? = 'sg' and visa_at is not null))
          and (status <> 'handedBack' or handed_back_at > ?)
        order by received_at desc
        """,
        hostId,
        hostId,
        now.instant().minus(Duration.ofDays(30)));
  }

  /** Those of the signed-in person's directorate. */
  @GetMapping("/mine")
  @Transactional(readOnly = true)
  public List<SignFolder> mine(@AuthenticationPrincipal User me) {
    if (!me.role().isStaff() || me.directorateId() == null) return List.of();
    return db.list(
        SignFolder.class,
        "where from_directorate_id = ? order by received_at desc limit 300",
        me.directorateId());
  }

  /** Who did what with it, oldest first. */
  @GetMapping("/{id}/history")
  @Transactional(readOnly = true)
  public List<Step> history(@AuthenticationPrincipal User me, @PathVariable String id) {
    if (!db.get(SignFolder.class, id).visibleTo(me)) throw ApiException.notFound();
    return db.list(Step.class, "where folder_id = ? order by id", id);
  }

  @PostMapping
  public SignFolder log(@AuthenticationPrincipal User me, @Valid @RequestBody Form f) {
    me.mustRunDesk(f.hostId());
    var from = db.get(Directorate.class, f.fromDirectorateId());
    var s =
        db.insert(
            new SignFolder(
                Text.id(),
                f.hostId(),
                f.subject().strip(),
                from.id(),
                from.nameFr(),
                from.nameAr(),
                f.priority(),
                f.dueAt(),
                files.check(f.photo(), Files.Kind.folder, f.hostId()),
                Text.clean(f.note()),
                now.instant(),
                me.displayName(),
                Status.waiting,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                0));
    return traced(me, AuditAction.folderLogged, s, null);
  }

  @PutMapping("/{id}")
  public SignFolder save(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Form f) {
    var before = desk(me, id);
    if (before.status() != Status.waiting) throw ApiException.wrongState();
    var from = db.get(Directorate.class, f.fromDirectorateId());
    var photo =
        f.photo() != null && f.photo().equals(before.photo())
            ? before.photo()
            : files.check(f.photo(), Files.Kind.folder, before.hostId());
    return traced(
        me,
        AuditAction.folderEdited,
        db.update(SignFolder.class, id)
            .ifVersion(f.version())
            .set("subject", f.subject().strip())
            .set("fromDirectorateId", from.id())
            .set("fromNameFr", from.nameFr())
            .set("fromNameAr", from.nameAr())
            .set("priority", f.priority())
            .set("dueAt", f.dueAt())
            .set("photo", photo)
            .set("note", Text.clean(f.note()))
            .run(),
        null);
  }

  /** Signed on paper: marked by the head of the office or by the secretary. */
  @PostMapping("/{id}/sign")
  public SignFolder sign(@AuthenticationPrincipal User me, @PathVariable String id) {
    return traced(
        me,
        AuditAction.folderSigned,
        waiting(me, id).set("status", Status.signed).set("decidedAt", now.instant()).run(),
        null);
  }

  @PostMapping("/{id}/return")
  public SignFolder giveBack(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Remark body) {
    var remark = Text.clean(body.remark());
    return traced(
        me,
        AuditAction.folderReturned,
        waiting(me, id)
            .set("status", Status.returned)
            .set("remark", remark)
            .set("decidedAt", now.instant())
            .run(),
        remark);
  }

  /** The SG approves it: it moves on to the Minister's desk. */
  @PostMapping("/{id}/visa")
  public SignFolder visa(@AuthenticationPrincipal User me, @PathVariable String id) {
    return traced(
        me,
        AuditAction.folderVisaed,
        waiting(me, id)
            .when("host_id = 'sg'")
            .set("hostId", Office.minister)
            .set("visaAt", now.instant())
            .set("visaBy", me.displayName())
            .set("wantedAt", null)
            .set("broughtAt", null)
            .run(),
        null);
  }

  /** "Apportez-le moi". */
  @PostMapping("/{id}/want")
  public SignFolder want(@AuthenticationPrincipal User me, @PathVariable String id) {
    me.mustHead(office(me, id).hostId());
    return traced(
        me,
        AuditAction.folderWanted,
        waiting(me, id).set("wantedAt", now.instant()).run(),
        null);
  }

  @PostMapping("/{id}/brought")
  public SignFolder brought(@AuthenticationPrincipal User me, @PathVariable String id) {
    desk(me, id);
    return traced(
        me,
        AuditAction.folderBrought,
        waiting(me, id).set("broughtAt", now.instant()).run(),
        null);
  }

  /** Back on the desk: a change of mind, or it came back corrected. */
  @PostMapping("/{id}/reopen")
  public SignFolder reopen(@AuthenticationPrincipal User me, @PathVariable String id) {
    office(me, id);
    return traced(
        me,
        AuditAction.folderReopened,
        db.update(SignFolder.class, id)
            .whenStatus(Status.signed, Status.returned)
            .set("status", Status.waiting)
            .set("remark", null)
            .set("decidedAt", null)
            .set("wantedAt", null)
            .set("broughtAt", null)
            .run(),
        null);
  }

  /** Given back to the directorate. */
  @PostMapping("/{id}/hand-back")
  public SignFolder handBack(@AuthenticationPrincipal User me, @PathVariable String id) {
    desk(me, id);
    return traced(
        me,
        AuditAction.folderHandedBack,
        db.update(SignFolder.class, id)
            .whenStatus(Status.signed, Status.returned)
            .set("status", Status.handedBack)
            .set("handedBackAt", now.instant())
            .run(),
        null);
  }

  /** Undoes the SG's visa, as long as the Minister's side has not touched the folder. */
  @PostMapping("/{id}/recall")
  public SignFolder recall(@AuthenticationPrincipal User me, @PathVariable String id) {
    var f = db.get(SignFolder.class, id);
    if (!f.visibleTo(me)) throw ApiException.notFound();
    me.mustBeInCabinet(Office.sg);
    return traced(
        me,
        AuditAction.folderReopened,
        db.update(SignFolder.class, id)
            .whenStatus(Status.waiting)
            .when(
                "host_id = 'minister' and visa_at is not null"
                    + " and wanted_at is null and brought_at is null")
            .set("hostId", Office.sg)
            .set("visaAt", null)
            .set("visaBy", null)
            .run(),
        null);
  }

  /** Undoes a hand-back: the folder is again signed, or returned, at the secretariat. */
  @PostMapping("/{id}/take-back")
  public SignFolder takeBack(@AuthenticationPrincipal User me, @PathVariable String id) {
    desk(me, id);
    var decision =
        db.first(
                Step.class,
                "where folder_id = ? and action in ('folderSigned', 'folderReturned')"
                    + " order by id desc",
                id)
            .map(Step::action)
            .orElse(AuditAction.folderSigned);
    return traced(
        me,
        AuditAction.folderReopened,
        db.update(SignFolder.class, id)
            .whenStatus(Status.handedBack)
            .set("status", decision == AuditAction.folderReturned ? Status.returned : Status.signed)
            .set("handedBackAt", null)
            .run(),
        null);
  }

  private Db.Change<SignFolder> waiting(User me, String id) {
    var f = office(me, id);
    // The office is checked again in the statement: the SG may have just sent it on.
    return db.update(SignFolder.class, id)
        .whenStatus(Status.waiting)
        .when("host_id = ?", f.hostId());
  }

  private SignFolder office(User me, String id) {
    var f = db.get(SignFolder.class, id);
    if (!f.visibleTo(me)) throw ApiException.notFound();
    me.mustBeInCabinet(f.hostId());
    return f;
  }

  private SignFolder desk(User me, String id) {
    var f = office(me, id);
    me.mustRunDesk(f.hostId());
    return f;
  }

  private SignFolder traced(User me, AuditAction action, SignFolder f, String detail) {
    audit.record(me, action, f.subject(), detail);
    db.sql(
            "insert into folder_steps (folder_id, at, action, actor_name, detail)"
                + " values (?, ?, ?, ?, ?)",
            f.id(),
            now.instant(),
            action,
            me.displayName(),
            detail)
        .update();
    return changed(f);
  }

  private SignFolder changed(SignFolder f) {
    events.publishEvent(new Changed("folders", f.hostId(), f.id(), f::visibleTo));
    return f;
  }
}
