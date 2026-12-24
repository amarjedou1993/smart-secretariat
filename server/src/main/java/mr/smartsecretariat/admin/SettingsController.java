package mr.smartsecretariat.admin;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.Map;
import java.util.Set;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.live.Changed;
import mr.smartsecretariat.security.User;
import mr.smartsecretariat.staff.Preferences.AlertType;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Settings of the whole installation (one row). */
@RestController
@RequestMapping("/api/settings")
@Transactional
public class SettingsController {
  private final Db db;
  private final Audit audit;
  private final ApplicationEventPublisher events;

  public SettingsController(Db db, Audit audit, ApplicationEventPublisher events) {
    this.db = db;
    this.audit = audit;
    this.events = events;
  }

  public enum AppModule {
    audiences,
    instructions,
    meetings,
    folders,
    brief,
    organs,
    sgOffice,
    performance,
    protocol,
    wall,
    calls,
    speeches,
    spoken
  }

  public enum ProtocolKind {
    holiday,
    nationalDay,
    observance
  }

  public record ProtocolDay(
      @NotBlank String id,
      @NotNull ProtocolKind kind,
      @NotBlank @Size(max = 200) String nameFr,
      @NotBlank @Size(max = 200) String nameAr,
      @Min(1) @Max(12) int month,
      @Min(1) @Max(31) int day,
      boolean hijri) {}

  /** null means what is built into the apps: protocolDays, and the sound of an alert not in sounds. Times are minutes after midnight. */
  public record AppSettings(
      @NotBlank @Size(max = 200) String ministryFr,
      @NotBlank @Size(max = 200) String ministryAr,
      @NotNull @Size(max = 30) List<@NotBlank @Size(max = 200) String> rooms,
      @Min(1) @Max(240) int reminderMinutes,
      boolean voice,
      @NotNull Set<AppModule> modulesOff,
      @Min(0) @Max(1439) int prayerStart,
      @Min(0) @Max(1439) int prayerEnd,
      @Min(-2) @Max(2) int hijriAdjust,
      @Valid @Size(max = 400) List<ProtocolDay> protocolDays,
      Map<@NotNull AlertType, @NotBlank @Size(max = 40) String> sounds) {
    static final AppSettings DEFAULT =
        new AppSettings(
            "Ministère de la Culture",
            "وزارة الثقافة",
            List.of(),
            10,
            true,
            Set.of(),
            13 * 60 + 30,
            15 * 60,
            0,
            null,
            null);
  }

  @Table("settings")
  record Row(int id, AppSettings value) {}

  @GetMapping
  @Transactional(readOnly = true)
  public AppSettings get() {
    return db.first(Row.class, "where id = 1").map(Row::value).orElse(AppSettings.DEFAULT);
  }

  @PutMapping
  public AppSettings save(@AuthenticationPrincipal User me, @Valid @RequestBody AppSettings body) {
    me.mustBeSuperAdmin();
    if (body.prayerEnd() < body.prayerStart()) throw ApiException.invalid("invalid");
    db.upsert(new Row(1, body), "id");
    audit.record(me, AuditAction.settingsChanged, body.ministryFr(), null);
    // The lobby's TV shows the ministry's name too.
    events.publishEvent(new Changed("settings", null, null, u -> true));
    return body;
  }
}
