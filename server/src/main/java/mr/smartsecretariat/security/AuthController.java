package mr.smartsecretariat.security;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.Locale;
import java.util.Set;
import mr.smartsecretariat.admin.Audit;
import mr.smartsecretariat.admin.AuditAction;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Text;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Signing in. A browser gets a cookie; the Android app gets a token; a tablet
 * is first assigned to its person with a one-time code, then opens with a PIN.
 */
@RestController
@RequestMapping("/api/auth")
public class AuthController {
  private static final Logger log = LoggerFactory.getLogger(AuthController.class);

  /** Wrong tries in a row before a pause (1 minute, then double each time). */
  private static final int FREE_TRIES = 5;

  /** Wrong PINs in a row before the tablet must be assigned again. */
  private static final int PIN_TRIES = 15;

  private final Db db;
  private final Now now;
  private final Secrets secrets;
  private final Sessions sessions;
  private final SessionCookie cookie;
  private final Throttle throttle;
  private final Audit audit;

  public AuthController(
      Db db,
      Now now,
      Secrets secrets,
      Sessions sessions,
      SessionCookie cookie,
      Throttle throttle,
      Audit audit) {
    this.db = db;
    this.now = now;
    this.secrets = secrets;
    this.sessions = sessions;
    this.cookie = cookie;
    this.throttle = throttle;
    this.audit = audit;
  }

  /** secretProvisional: the super-admin chose this password or PIN, the person should change it. */
  public record Me(
      String uid,
      String personId,
      String displayName,
      String initials,
      Role role,
      Set<Grant> grants,
      boolean secretProvisional) {}

  public record Login(@NotBlank @Size(max = 200) String email, @NotBlank @Size(max = 200) String password) {}

  public record SignedIn(String token, Me user) {}

  public record Enrol(
      @NotBlank @Size(max = 20) String code,
      @Size(max = 100) String name,
      @Size(max = 40) String platform) {}

  public record Enrolled(String deviceToken, String personId, String displayName, String initials) {}

  public record PinSignIn(
      @NotBlank @Size(max = 100) String deviceToken, @NotBlank @Size(max = 8) String pin) {}

  public record NewSecret(@NotBlank @Size(max = 200) String current, @NotBlank @Size(max = 200) String next) {}

  @GetMapping("/me")
  public Me me(@AuthenticationPrincipal User me) {
    return view(db.get(Account.class, me.uid()));
  }

  /** Browser: the session travels in an HttpOnly cookie, the body never holds it. */
  @PostMapping("/login")
  public ResponseEntity<Me> login(@Valid @RequestBody Login body, HttpServletRequest request) {
    var account = checkPassword(body, request);
    var token = sessions.open(account.id(), null);
    return ResponseEntity.ok()
        .header(HttpHeaders.SET_COOKIE, cookie.holding(token).toString())
        .body(view(account));
  }

  /** The same for the Android app, which sends the token itself (Authorization: Bearer). */
  @PostMapping("/token")
  public SignedIn token(@Valid @RequestBody Login body, HttpServletRequest request) {
    var account = checkPassword(body, request);
    return new SignedIn(sessions.open(account.id(), null), view(account));
  }

  @PostMapping("/device/enrol")
  @Transactional
  public Enrolled enrol(@Valid @RequestBody Enrol body, HttpServletRequest request) {
    var address = request.getRemoteAddr();
    throttle.check(address);
    var code = body.code().strip().toUpperCase(Locale.ROOT);
    // Deleting it is what makes the code work only once, even if typed twice at once.
    var accountId =
        db.sql(
                "delete from enrolment_codes where code_hash = ? and expires_at > ?"
                    + " returning account_id",
                Secrets.fingerprint(code),
                now.instant())
            .query(String.class)
            .optional();
    if (accountId.isEmpty()) {
      throttle.failed(address);
      throw ApiException.unauthorized("wrong-code");
    }
    var account = db.get(Account.class, accountId.get());
    var token = Secrets.token();
    var at = now.instant();
    var name = Text.clean(body.name());
    db.insert(
        new Device(
            Text.id(),
            account.id(),
            Secrets.fingerprint(token),
            name == null ? account.displayName() : name,
            body.platform(),
            null,
            null,
            at,
            at));
    audit.record(account.id(), account.displayName(), AuditAction.deviceEnrolled, account.displayName(), name);
    return new Enrolled(token, account.personId(), account.displayName(), account.initials());
  }

  /** Not a transaction: a failed try must stay counted when the request is refused. */
  @PostMapping("/device/sign-in")
  public SignedIn signIn(@Valid @RequestBody PinSignIn body, HttpServletRequest request) {
    var address = request.getRemoteAddr();
    throttle.check(address);
    var device =
        db.first(Device.class, "where token_hash = ?", Secrets.fingerprint(body.deviceToken()))
            .orElse(null);
    if (device == null) {
      throttle.failed(address);
      throw ApiException.unauthorized("wrong-code");
    }
    var account = db.get(Account.class, device.accountId());
    countTry(account);
    if (!secrets.matches(body.pin(), account.secretHash())) {
      throttle.failed(address);
      var tries = db.get(Account.class, account.id()).failedAttempts();
      if (tries >= PIN_TRIES) {
        log.warn("Device {} removed after {} wrong PINs", device.id(), tries);
        sessions.endOfDevice(device.id());
        db.sql("delete from devices where id = ?", device.id()).update();
        // A new code gives a fresh start; the count protected this device only.
        forgetTries(account);
        audit.record(
            account.id(), account.displayName(), AuditAction.deviceRemoved, device.name(), "PIN");
        throw ApiException.unauthorized("wrong-code");
      }
      throw ApiException.unauthorized("wrong-pin");
    }
    accept(account);
    return new SignedIn(sessions.open(account.id(), device.id()), view(account));
  }

  @PostMapping("/logout")
  public ResponseEntity<Void> logout(@AuthenticationPrincipal User me) {
    sessions.end(me.sessionId());
    return ResponseEntity.noContent()
        .header(HttpHeaders.SET_COOKIE, cookie.cleared().toString())
        .build();
  }

  /** Changes one's own password or PIN; the account's other sessions end. */
  @PostMapping("/secret")
  public void change(@AuthenticationPrincipal User me, @Valid @RequestBody NewSecret body) {
    var account = db.get(Account.class, me.uid());
    countTry(account);
    if (!secrets.matches(body.current(), account.secretHash())) {
      throw ApiException.invalid("wrong-credentials");
    }
    forgetTries(account);
    if (account.kind() == Account.Kind.device) {
      Secrets.checkPin(body.next());
    } else {
      Secrets.checkPassword(body.next());
    }
    db.update(Account.class, me.uid())
        .set("secretHash", secrets.hash(body.next()))
        .set("secretProvisional", false)
        .run();
    sessions.endOthers(me);
    audit.record(me, AuditAction.secretChanged, me.displayName(), null);
  }

  private Account checkPassword(Login body, HttpServletRequest request) {
    var address = request.getRemoteAddr();
    throttle.check(address);
    var account =
        db.first(
                Account.class,
                "where email = ? and kind = 'dashboard'",
                body.email().strip().toLowerCase(Locale.ROOT))
            .orElse(null);
    if (account != null) countTry(account);
    if (!secrets.matches(body.password(), account == null ? null : account.secretHash())) {
      throttle.failed(address);
      log.info("Refused sign-in from {}", address);
      throw ApiException.unauthorized("wrong-credentials");
    }
    accept(account);
    return account;
  }

  /**
   * Counts the try before checking the secret, in one statement: a hundred
   * simultaneous guesses count as a hundred, not as one.
   */
  private void countTry(Account account) {
    var at = now.instant();
    var counted =
        db.sql(
                """
                update accounts set failed_attempts = failed_attempts + 1,
                  locked_until = case when failed_attempts + 1 >= ? then
                    ?::timestamptz + interval '1 minute' * power(2, least(failed_attempts + 1 - ?, 5))
                  end
                where id = ? and (locked_until is null or locked_until <= ?)
                """,
                FREE_TRIES,
                at,
                FREE_TRIES,
                account.id(),
                at)
            .update();
    if (counted == 0) throw ApiException.tooMany();
  }

  private void forgetTries(Account account) {
    db.sql("update accounts set failed_attempts = 0, locked_until = null where id = ?", account.id())
        .update();
  }

  private void accept(Account account) {
    forgetTries(account);
    // An archived person keeps no access.
    var active =
        db.sql("select coalesce((select active from people where id = ?), true)", account.personId())
            .query(Boolean.class)
            .single();
    if (!active) throw ApiException.unauthorized("not-authorized");
  }

  private Me view(Account a) {
    var grants =
        db
            .sql("select permission, host_id from grants where person_id = ?", a.personId())
            .query(
                (rs, n) ->
                    new Grant(
                        Permission.valueOf(rs.getString(1)), Office.valueOf(rs.getString(2))))
            .list();
    return new Me(
        a.id(),
        a.personId(),
        a.displayName(),
        a.initials(),
        a.role(),
        Set.copyOf(grants),
        a.secretProvisional());
  }
}
