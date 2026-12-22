package mr.smartsecretariat.calls;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Duration;
import java.time.Instant;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.TimeUnit;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import tools.jackson.databind.json.JsonMapper;

/**
 * Voice calls. The server only introduces the two devices (WebRTC
 * signalling): the sound goes straight from one to the other, encrypted, and
 * is never heard or kept here. Only the two sides can see a call.
 */
@RestController
@RequestMapping("/api/calls")
@Transactional
public class Calls {
  private static final Duration HISTORY = Duration.ofDays(7);
  private static final Duration RINGS = Duration.ofSeconds(45);

  private final Db db;
  private final Now now;
  private final JsonMapper json;
  private final ApplicationEventPublisher events;

  public Calls(Db db, Now now, JsonMapper json, ApplicationEventPublisher events) {
    this.db = db;
    this.now = now;
    this.json = json;
    this.events = events;
  }

  public enum Status {
    ringing,
    accepted,
    declined,
    missed,
    busy,
    cancelled,
    ended
  }

  /** WebRTC session description. */
  public record Sdp(@NotBlank @Size(max = 20) String type, @NotBlank @Size(max = 50_000) String sdp) {}

  @Table("calls")
  public record VoiceCall(
      String id,
      String fromUid,
      String fromLine,
      String fromName,
      String toLine,
      String toName,
      Instant createdAt,
      Status status,
      Instant answeredAt,
      Instant endedAt,
      Sdp offer,
      Sdp answer) {}

  /** toLine: a person's id, or desk-minister / desk-sg for a secretariat. */
  public record Start(@NotBlank @Size(max = 64) String toLine, @NotNull @Valid Sdp offer) {}

  public record NewStatus(@NotNull Status status) {}

  public record Candidate(
      @NotNull @Size(max = 2000) String candidate,
      @Size(max = 64) String sdpMid,
      Integer sdpMLineIndex) {}

  public record Received(long seq, Candidate candidate) {}

  /** This account's calls of the last 7 days, newest first. */
  @GetMapping
  @Transactional(readOnly = true)
  public List<VoiceCall> recent(@AuthenticationPrincipal User me) {
    return db.list(
        VoiceCall.class,
        "where created_at > ? and (from_uid = ? or to_line = ?) order by created_at desc",
        now.instant().minus(HISTORY),
        me.uid(),
        me.line());
  }

  @GetMapping("/{id}")
  @Transactional(readOnly = true)
  public VoiceCall one(@AuthenticationPrincipal User me, @PathVariable String id) {
    return mine(me, db.get(VoiceCall.class, id));
  }

  /** The two offices and the super-admin call; anyone may call back. */
  @PostMapping
  public VoiceCall start(@AuthenticationPrincipal User me, @Valid @RequestBody Start body) {
    var line = me.line();
    // Without a person, nobody can call this account back.
    var from = line != null ? line : "uid-" + me.uid();
    var to = body.toLine();
    if (to.equals(from)) throw ApiException.invalid("wrong-line");
    var places =
        me.role().isPrincipal() || me.role().isDesk() || me.role() == Role.superAdmin;
    if (!places) {
      var calledMe =
          db.sql(
                  "select count(*) from calls where from_line = ? and to_line = ? and created_at > ?",
                  to,
                  line,
                  now.instant().minus(HISTORY))
              .query(Integer.class)
              .single();
      User.must(calledMe > 0);
    }
    var c =
        db.insert(
            new VoiceCall(
                Text.id(),
                me.uid(),
                from,
                me.displayName(),
                to,
                nameOf(to),
                now.instant(),
                Status.ringing,
                null,
                null,
                body.offer(),
                null));
    return changed(c);
  }

  private String nameOf(String line) {
    var desk =
        Arrays.stream(Office.values()).filter(o -> o.deskLine().equals(line)).findFirst();
    // The apps show a desk line in the person's language.
    if (desk.isPresent()) return line;
    return db.find(Person.class, line)
        .filter(Person::active)
        .map(Person::fullName)
        .orElseThrow(() -> ApiException.invalid("wrong-line"));
  }

  /** The first device to answer has the call. */
  @PostMapping("/{id}/answer")
  public VoiceCall answer(
      @AuthenticationPrincipal User me, @PathVariable String id, @Valid @RequestBody Sdp body) {
    if (!isCallee(me, mine(me, db.get(VoiceCall.class, id)))) throw ApiException.forbidden();
    return changed(
        db.update(VoiceCall.class, id)
            .whenStatus(Status.ringing)
            .set("status", Status.accepted)
            .set("answer", body)
            .set("answeredAt", now.instant())
            .run());
  }

  /** The caller cancels, gives up (missed) or hangs up; the callee declines, is busy or hangs up. */
  @PostMapping("/{id}/status")
  public VoiceCall status(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @Valid @RequestBody NewStatus body) {
    var c = mine(me, db.get(VoiceCall.class, id));
    var next = body.status();
    var allowed =
        next == Status.ended
            || (c.fromUid.equals(me.uid())
                ? Set.of(Status.cancelled, Status.missed)
                : Set.of(Status.declined, Status.busy))
                .contains(next);
    if (!allowed) throw ApiException.invalid("invalid");
    return changed(
        db.update(VoiceCall.class, id)
            .whenStatus(next == Status.ended ? Status.accepted : Status.ringing)
            .set("status", next)
            .set("endedAt", now.instant())
            .run());
  }

  @PostMapping("/{id}/candidates")
  public void addCandidate(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @Valid @RequestBody Candidate body) {
    var c = mine(me, db.get(VoiceCall.class, id));
    if (c.status != Status.ringing && c.status != Status.accepted) throw ApiException.wrongState();
    var side = c.fromUid.equals(me.uid()) ? "caller" : "callee";
    var count =
        db.sql("select count(*) from call_candidates where call_id = ? and side = ?", id, side)
            .query(Integer.class)
            .single();
    if (count >= 100) throw ApiException.wrongState();
    db.sql(
            "insert into call_candidates (call_id, side, candidate) values (?, ?, ?::jsonb)",
            id,
            side,
            json.writeValueAsString(body))
        .update();
    changed(c);
  }

  /** What the other side sent after {@code after} (0 for all). */
  @GetMapping("/{id}/candidates")
  @Transactional(readOnly = true)
  public List<Received> candidates(
      @AuthenticationPrincipal User me,
      @PathVariable String id,
      @RequestParam(defaultValue = "0") long after) {
    var c = mine(me, db.get(VoiceCall.class, id));
    return db.sql(
            "select seq, candidate from call_candidates"
                + " where call_id = ? and side = ? and seq > ? order by seq",
            id,
            c.fromUid.equals(me.uid()) ? "callee" : "caller",
            after)
        .query(
            (rs, n) ->
                new Received(rs.getLong(1), json.readValue(rs.getString(2), Candidate.class)))
        .list();
  }

  /** The caller's device disappeared while it rang; old calls' network addresses are not kept. */
  @Scheduled(fixedDelay = 15, timeUnit = TimeUnit.SECONDS)
  public void tidy() {
    var late =
        db.list(
            VoiceCall.class,
            "where status = 'ringing' and created_at < ?",
            now.instant().minus(RINGS));
    for (var c : late) {
      db.update(VoiceCall.class, c.id)
          .whenStatus(Status.ringing)
          .set("status", Status.missed)
          .set("endedAt", now.instant())
          .tryRun()
          .ifPresent(this::changed);
    }
    db.sql(
            "delete from call_candidates where call_id in"
                + " (select id from calls where status not in ('ringing', 'accepted'))")
        .update();
    db.sql(
            "update calls set offer = null, answer = null"
                + " where status not in ('ringing', 'accepted') and offer is not null")
        .update();
  }

  private static boolean isCallee(User me, VoiceCall c) {
    return c.toLine.equals(me.line()) && !c.fromUid.equals(me.uid());
  }

  private static VoiceCall mine(User me, VoiceCall c) {
    if (!c.fromUid.equals(me.uid()) && !isCallee(me, c)) throw ApiException.notFound();
    return c;
  }

  private VoiceCall changed(VoiceCall c) {
    events.publishEvent(
        new Changed(
            "calls", null, c.id, u -> u.uid().equals(c.fromUid) || c.toLine.equals(u.line())));
    return c;
  }
}
