package mr.smartsecretariat.security;

import java.time.Instant;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.ServerSettings;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Who is signed in. A session is a random token; the server keeps its
 * fingerprint and can end it at any moment, which a self-contained token
 * (JWT) would not allow.
 */
@Component
public class Sessions {
  @Table("sessions")
  record Session(
      String id,
      String tokenHash,
      String accountId,
      String deviceId,
      Instant createdAt,
      Instant lastSeen,
      Instant expiresAt) {}

  /** These sessions are over: their live connections must be closed. */
  public record Ended(List<String> sessionIds) {}

  private static final String VALID =
      """
      select a.id uid, a.person_id, a.display_name, a.initials, a.role, p.directorate_id,
             (select string_agg(g.permission || ':' || g.host_id, ',') from grants g
               where g.person_id = p.id) grants,
             s.id session_id, s.device_id, s.last_seen
      from sessions s
      join accounts a on a.id = s.account_id
      left join people p on p.id = a.person_id
      where s.expires_at > ? and coalesce(p.active, true)
        and s.last_seen > case when s.device_id is null then ?::timestamptz else ?::timestamptz end
      """;

  private final Db db;
  private final Now now;
  private final ServerSettings settings;
  private final ApplicationEventPublisher events;

  public Sessions(Db db, Now now, ServerSettings settings, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.settings = settings;
    this.events = events;
  }

  /** Opens a session and returns its token, seen only this once. */
  public String open(String accountId, String deviceId) {
    var token = Secrets.token();
    var at = now.instant();
    var life = deviceId == null ? settings.webMax() : settings.deviceMax();
    db.insert(
        new Session(
            Text.id(),
            Secrets.fingerprint(token),
            accountId,
            deviceId,
            at,
            at,
            at.plus(life)));
    return token;
  }

  public Optional<User> find(String token) {
    return valid("and s.token_hash = ?", Secrets.fingerprint(token));
  }

  /** Used by live connections, which outlive the request that opened them. */
  public Optional<User> findById(String sessionId) {
    return valid("and s.id = ?", sessionId);
  }

  private Optional<User> valid(String and, String key) {
    var at = now.instant();
    return db.sql(VALID + and, at, at.minus(settings.webIdle()), at.minus(settings.deviceIdle()), key)
        .query(
            (rs, n) ->
                new User(
                    rs.getString("uid"),
                    rs.getString("person_id"),
                    rs.getString("display_name"),
                    rs.getString("initials"),
                    Role.valueOf(rs.getString("role")),
                    rs.getString("directorate_id"),
                    grants(rs.getString("grants")),
                    rs.getString("session_id"),
                    rs.getString("device_id")))
        .optional();
  }

  private static Set<Grant> grants(String all) {
    if (all == null) return Set.of();
    return Arrays.stream(all.split(","))
        .map(g -> g.split(":"))
        .map(g -> new Grant(Permission.valueOf(g[0]), Office.valueOf(g[1])))
        .collect(Collectors.toUnmodifiableSet());
  }

  /** Written at most once a minute. */
  public void touch(String sessionId) {
    var at = now.instant();
    db.sql(
            "update sessions set last_seen = ? where id = ? and last_seen < ?",
            at,
            sessionId,
            at.minusSeconds(60))
        .update();
  }

  public void end(String sessionId) {
    endWhere("id = ?", sessionId);
  }

  public void endOfAccount(String accountId) {
    endWhere("account_id = ?", accountId);
  }

  public void endOfDevice(String deviceId) {
    endWhere("device_id = ?", deviceId);
  }

  public void endOthers(User me) {
    endWhere("account_id = ? and id <> ?", me.uid(), me.sessionId());
  }

  public void endOfPerson(String personId) {
    endWhere("account_id in (select id from accounts where person_id = ?)", personId);
  }

  private void endWhere(String where, Object... params) {
    var ids =
        db.sql("delete from sessions where " + where + " returning id", params)
            .query(String.class)
            .list();
    if (!ids.isEmpty()) events.publishEvent(new Ended(ids));
  }

  @Scheduled(fixedDelay = 3_600_000)
  void forgetOld() {
    var at = now.instant();
    endWhere(
        "expires_at < ? or last_seen < case when device_id is null"
            + " then ?::timestamptz else ?::timestamptz end",
        at,
        at.minus(settings.webIdle()),
        at.minus(settings.deviceIdle()));
  }
}
