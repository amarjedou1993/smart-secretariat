package mr.smartsecretariat.security;

import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Now;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** Slows down guessing from one address: 20 failures in 10 minutes, then a wait. */
@Component
public class Throttle {
  private static final int LIMIT = 20;
  private static final Duration WINDOW = Duration.ofMinutes(10);

  private record Count(Instant since, int failures) {}

  private final Map<String, Count> counts = new ConcurrentHashMap<>();
  private final Now now;

  public Throttle(Now now) {
    this.now = now;
  }

  public void check(String address) {
    var c = counts.get(address);
    if (c != null && !over(c) && c.failures >= LIMIT) throw ApiException.tooMany();
  }

  public void failed(String address) {
    counts.merge(
        address,
        new Count(now.instant(), 1),
        (old, fresh) -> over(old) ? fresh : new Count(old.since, old.failures + 1));
  }

  private boolean over(Count c) {
    return c.since.plus(WINDOW).isBefore(now.instant());
  }

  @Scheduled(fixedDelay = 600_000)
  void forget() {
    counts.values().removeIf(this::over);
  }
}
