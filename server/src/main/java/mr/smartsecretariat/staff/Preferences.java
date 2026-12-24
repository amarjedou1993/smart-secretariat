package mr.smartsecretariat.staff;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.User;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** What each account chose for itself: its sounds, and the boxes of each of its screens. */
@RestController
@RequestMapping("/api/preferences")
@Transactional
public class Preferences {
  private static final String KEY = "[A-Za-z0-9_-]{1,40}";

  private final Db db;
  private final ApplicationEventPublisher events;

  public Preferences(Db db, ApplicationEventPublisher events) {
    this.db = db;
    this.events = events;
  }

  /** The kinds of alert that can have their own sound. */
  public enum AlertType {
    vip,
    urgent,
    folder,
    meeting,
    protocol,
    summons,
    call,
    update
  }

  /** sounds: only those changed; the others follow the settings of the installation. */
  public record Choices(
      @NotNull Map<@NotNull AlertType, @NotBlank @Pattern(regexp = KEY) String> sounds) {}

  @Table("preferences")
  record Row(String accountId, Choices value) {}

  /** In display order. */
  public record Box(@NotBlank @Pattern(regexp = KEY) String id, boolean hidden) {}

  public record Boxes(@NotNull @Size(max = 40) List<@NotNull @Valid Box> boxes) {}

  @Table("layouts")
  record Layout(String accountId, String deviceId, String screen, List<Box> boxes) {}

  @GetMapping
  @Transactional(readOnly = true)
  public Choices mine(@AuthenticationPrincipal User me) {
    return db.first(Row.class, "where account_id = ?", me.uid())
        .map(Row::value)
        .orElse(new Choices(Map.of()));
  }

  @PutMapping
  public Choices save(@AuthenticationPrincipal User me, @Valid @RequestBody Choices body) {
    db.upsert(new Row(me.uid(), body), "accountId");
    changed(me);
    return body;
  }

  /**
   * What the account swiped out of its own lists, « call_7f3a », and the time the thing had then:
   * the app hides it until it changes. The records themselves stay.
   */
  public record Cleared(
      @NotNull @Size(max = 1000)
          Map<@NotNull String, @NotNull @PositiveOrZero Long> items) {}

  /** « call_7f3a »: checked by hand, for Spring cannot name a wrong key that holds a quote. */
  private static final java.util.regex.Pattern ITEM =
      java.util.regex.Pattern.compile("[A-Za-z0-9_:-]{1,120}");

  @Table("cleared")
  record ClearedRow(String accountId, String item, long at) {}

  @GetMapping("/cleared")
  @Transactional(readOnly = true)
  public Cleared cleared(@AuthenticationPrincipal User me) {
    return new Cleared(
        db.list(ClearedRow.class, "where account_id = ?", me.uid()).stream()
            .collect(Collectors.toMap(ClearedRow::item, ClearedRow::at)));
  }

  /** Added to what is already cleared; 0 puts a thing back. */
  @PutMapping("/cleared")
  public void clear(@AuthenticationPrincipal User me, @Valid @RequestBody Cleared body) {
    if (!body.items().keySet().stream().allMatch(i -> ITEM.matcher(i).matches())) {
      throw ApiException.invalid("invalid");
    }
    db.lockName("cleared:" + me.uid());
    body.items()
        .forEach(
            (item, at) -> {
              db.sql("delete from cleared where account_id = ? and item = ?", me.uid(), item).update();
              if (at > 0) db.insert(new ClearedRow(me.uid(), item, at));
            });
    changed(me);
  }

  /** The boxes of this screen: kept for this tablet, or for the account in a browser. */
  @GetMapping("/layouts/{screen:" + KEY + "}")
  @Transactional(readOnly = true)
  public Boxes layout(@AuthenticationPrincipal User me, @PathVariable String screen) {
    return new Boxes(
        db.first(
                Layout.class,
                "where account_id = ? and device_id is not distinct from ?::text and screen = ?",
                me.uid(),
                me.deviceId(),
                screen)
            .map(Layout::boxes)
            .orElse(List.of()));
  }

  @PutMapping("/layouts/{screen:" + KEY + "}")
  public Boxes saveLayout(
      @AuthenticationPrincipal User me,
      @PathVariable String screen,
      @Valid @RequestBody Boxes body) {
    if (body.boxes().stream().map(Box::id).distinct().count() < body.boxes().size()) {
      throw ApiException.invalid("invalid");
    }
    db.lockName("layout:" + me.uid());
    delete(me, screen);
    db.insert(new Layout(me.uid(), me.deviceId(), screen, body.boxes()));
    changed(me);
    return body;
  }

  /** Back to the default boxes. */
  @DeleteMapping("/layouts/{screen:" + KEY + "}")
  public void resetLayout(@AuthenticationPrincipal User me, @PathVariable String screen) {
    delete(me, screen);
    changed(me);
  }

  private void delete(User me, String screen) {
    db.sql(
            "delete from layouts where account_id = ?"
                + " and device_id is not distinct from ?::text and screen = ?",
            me.uid(),
            me.deviceId(),
            screen)
        .update();
  }

  private void changed(User me) {
    events.publishEvent(new Changed("preferences", null, null, u -> u.uid().equals(me.uid())));
  }
}
