package mr.smartsecretariat.common;

import java.security.SecureRandom;
import java.util.Arrays;
import java.util.Set;
import java.util.UUID;

public final class Text {
  private static final SecureRandom random = new SecureRandom();
  // No 0/O or 1/I: people read these codes aloud.
  private static final String CODE_LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  private static final Set<String> PARTICLES = Set.of("ould", "mint", "ben", "bint", "el", "al");

  private Text() {}

  public static String id() {
    return UUID.randomUUID().toString();
  }

  /** Trimmed, or null when there is nothing. */
  public static String clean(String s) {
    return s == null || s.isBlank() ? null : s.strip();
  }

  public static String code(int length) {
    var b = new StringBuilder();
    for (int i = 0; i < length; i++) {
      b.append(CODE_LETTERS.charAt(random.nextInt(CODE_LETTERS.length())));
    }
    return b.toString();
  }

  /** First letters of the first and last words, without "Ould" / "Mint" particles. */
  public static String initials(String fullName) {
    var words =
        Arrays.stream(fullName.strip().split("\\s+"))
            .filter(w -> !w.isEmpty() && !PARTICLES.contains(w.toLowerCase()))
            .toList();
    if (words.isEmpty()) return "?";
    var first = words.getFirst().substring(0, 1);
    var last = words.size() > 1 ? words.getLast().substring(0, 1) : "";
    return (first + last).toUpperCase();
  }
}
