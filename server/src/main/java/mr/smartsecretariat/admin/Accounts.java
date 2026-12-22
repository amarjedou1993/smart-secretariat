package mr.smartsecretariat.admin;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.ServerSettings;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Account;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.Secrets;
import mr.smartsecretariat.security.Sessions;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.dao.DuplicateKeyException;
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
import org.springframework.web.bind.annotation.RestController;

/** Accounts and roles. Super-admin only (see SecurityConfig, and checked again here). */
@RestController
@RequestMapping("/api/accounts")
@Transactional
public class Accounts {
  private final Db db;
  private final Now now;
  private final ServerSettings settings;
  private final Secrets secrets;
  private final Sessions sessions;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public Accounts(
      Db db,
      Now now,
      ServerSettings settings,
      Secrets secrets,
      Sessions sessions,
      Audit audit,
      ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.settings = settings;
    this.secrets = secrets;
    this.sessions = sessions;
    this.audit = audit;
    this.events = events;
  }

  /** enrolmentCode is only present in the answer that creates it: it is not kept. */
  public record View(
      String uid,
      String displayName,
      String initials,
      Role role,
      Account.Kind kind,
      String personId,
      String email,
      boolean locked,
      String enrolmentCode,
      Instant enrolmentCodeExpiresAt) {}

  /** personId may be null only for the wall screen, which then needs a displayName. */
  public record NewDevice(
      String personId, @Size(max = 200) String displayName, @NotNull Role role, @NotBlank String pin) {}

  public record NewDashboard(
      @NotBlank @Size(max = 200) String displayName,
      @NotNull Role role,
      @NotBlank @Email @Size(max = 200) String email,
      @NotBlank String password,
      String personId) {}

  public record NewRole(@NotNull Role role) {}

  public record Reset(@NotBlank String secret) {}

  private record Code(String accountId, Instant expiresAt) {}

  @GetMapping
  @Transactional(readOnly = true)
  public List<View> all(@AuthenticationPrincipal User me) {
    me.mustBeSuperAdmin();
    var codes =
        db.sql("select account_id, expires_at from enrolment_codes where expires_at > ?", now.instant())
            .query(
                (rs, n) -> new Code(rs.getString(1), rs.getTimestamp(2).toInstant()))
            .list();
    return db.list(Account.class, "order by display_name").stream()
        .map(
            a ->
                view(
                    a,
                    null,
                    codes.stream()
                        .filter(c -> c.accountId.equals(a.id()))
                        .map(Code::expiresAt)
                        .findFirst()
                        .orElse(null)))
        .toList();
  }

  @PostMapping("/device")
  public View createDevice(@AuthenticationPrincipal User me, @Valid @RequestBody NewDevice body) {
    me.mustBeSuperAdmin();
    Secrets.checkPin(body.pin());
    var name = Text.clean(body.displayName());
    if (body.personId() != null) {
      name = db.get(Person.class, body.personId()).fullName();
    } else if (body.role() != Role.wallScreen || name == null) {
      throw ApiException.invalid("person-needed");
    }
    var a = create(me, Account.Kind.device, body.role(), body.personId(), name, null, body.pin());
    return withNewCode(a);
  }

  @PostMapping("/dashboard")
  public View createDashboard(
      @AuthenticationPrincipal User me, @Valid @RequestBody NewDashboard body) {
    me.mustBeSuperAdmin();
    Secrets.checkPassword(body.password());
    var person = Text.clean(body.personId());
    if (person != null) db.get(Person.class, person);
    var email = body.email().strip().toLowerCase(Locale.ROOT);
    try {
      return view(
          create(
              me,
              Account.Kind.dashboard,
              body.role(),
              person,
              body.displayName().strip(),
              email,
              body.password()),
          null,
          null);
    } catch (DuplicateKeyException e) {
      throw new ApiException(HttpStatus.CONFLICT, "email-in-use");
    }
  }

  private Account create(
      User me,
      Account.Kind kind,
      Role role,
      String personId,
      String name,
      String email,
      String secret) {
    var a =
        db.insert(
            new Account(
                Text.id(),
                kind,
                role,
                personId,
                name,
                Text.initials(name),
                email,
                secrets.hash(secret),
                true,
                0,
                null,
                now.instant()));
    audit.record(me, AuditAction.accountCreated, name, role.name());
    events.publishEvent(Changed.forSuperAdmins("accounts", a.id()));
    return a;
  }

  /** A new tablet for this account. The previous unused code stops working. */
  @PostMapping("/{uid}/enrolment-code")
  public View newCode(@AuthenticationPrincipal User me, @PathVariable String uid) {
    me.mustBeSuperAdmin();
    var a = db.get(Account.class, uid);
    if (a.kind() != Account.Kind.device) throw ApiException.wrongState();
    audit.record(me, AuditAction.enrolmentCodeCreated, a.displayName(), null);
    return withNewCode(a);
  }

  private View withNewCode(Account a) {
    var code = Text.code(6);
    var until = now.instant().plus(settings.enrolmentCodeLife());
    db.sql("delete from enrolment_codes where account_id = ?", a.id()).update();
    db.sql(
            "insert into enrolment_codes (code_hash, account_id, expires_at) values (?, ?, ?)",
            Secrets.fingerprint(code),
            a.id(),
            until)
        .update();
    events.publishEvent(Changed.forSuperAdmins("accounts", a.id()));
    return view(a, code, until);
  }

  /** The person signs in again with the new rights. */
  @PutMapping("/{uid}/role")
  public View setRole(
      @AuthenticationPrincipal User me, @PathVariable String uid, @Valid @RequestBody NewRole body) {
    me.mustBeSuperAdmin();
    var before = db.lock(Account.class, uid);
    if (before.role() == Role.superAdmin && body.role() != Role.superAdmin) keepOneSuperAdmin();
    var a = db.update(Account.class, uid).set("role", body.role()).run();
    sessions.endOfAccount(uid);
    audit.record(
        me, AuditAction.roleChanged, a.displayName(), before.role() + " → " + body.role());
    events.publishEvent(Changed.forSuperAdmins("accounts", uid));
    return view(a, null, null);
  }

  /** Forgotten password or PIN: the super-admin sets a new one, to be changed by the person. */
  @PutMapping("/{uid}/secret")
  public void reset(
      @AuthenticationPrincipal User me, @PathVariable String uid, @Valid @RequestBody Reset body) {
    me.mustBeSuperAdmin();
    var a = db.get(Account.class, uid);
    if (a.kind() == Account.Kind.device) {
      Secrets.checkPin(body.secret());
    } else {
      Secrets.checkPassword(body.secret());
    }
    db.update(Account.class, uid)
        .set("secretHash", secrets.hash(body.secret()))
        .set("secretProvisional", true)
        .set("failedAttempts", 0)
        .set("lockedUntil", null)
        .run();
    sessions.endOfAccount(uid);
    audit.record(me, AuditAction.secretReset, a.displayName(), null);
  }

  /** Removes the account, its tablets and its sessions. What it did stays recorded. */
  @DeleteMapping("/{uid}")
  public void revoke(@AuthenticationPrincipal User me, @PathVariable String uid) {
    me.mustBeSuperAdmin();
    var a = db.lock(Account.class, uid);
    if (a.role() == Role.superAdmin) keepOneSuperAdmin();
    sessions.endOfAccount(uid);
    db.sql("delete from accounts where id = ?", uid).update();
    audit.record(me, AuditAction.accountRevoked, a.displayName(), a.role().name());
    events.publishEvent(Changed.forSuperAdmins("accounts", uid));
  }

  private void keepOneSuperAdmin() {
    db.lockName("super-admins");
    var count =
        db.sql("select count(*) from accounts where role = 'superAdmin'")
            .query(Integer.class)
            .single();
    if (count < 2) throw new ApiException(HttpStatus.CONFLICT, "last-super-admin");
  }

  private View view(Account a, String code, Instant codeUntil) {
    return new View(
        a.id(),
        a.displayName(),
        a.initials(),
        a.role(),
        a.kind(),
        a.personId(),
        a.email(),
        a.lockedUntil() != null && a.lockedUntil().isAfter(now.instant()),
        code,
        codeUntil);
  }
}
