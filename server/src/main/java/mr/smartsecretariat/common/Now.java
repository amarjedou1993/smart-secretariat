package mr.smartsecretariat.common;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import org.springframework.stereotype.Component;

/** The server's clock is the only one that counts; the ministry's time zone decides the day. */
@Component
public class Now {
  private final Clock clock;
  private final ServerSettings settings;

  public Now(Clock clock, ServerSettings settings) {
    this.clock = clock;
    this.settings = settings;
  }

  public Instant instant() {
    return clock.instant().truncatedTo(ChronoUnit.MILLIS);
  }

  public LocalDate today() {
    return LocalDate.ofInstant(instant(), settings.zone());
  }

  public Instant startOfToday() {
    return today().atStartOfDay(settings.zone()).toInstant();
  }

  public Instant endOfToday() {
    return today().plusDays(1).atStartOfDay(settings.zone()).toInstant();
  }
}
