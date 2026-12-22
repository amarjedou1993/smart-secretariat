package mr.smartsecretariat.security;

import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HexFormat;
import java.util.concurrent.Semaphore;
import java.util.regex.Pattern;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.ServerSettings;
import org.springframework.security.crypto.argon2.Argon2PasswordEncoder;
import org.springframework.stereotype.Component;

/** Passwords, PINs and tokens. Nothing here is ever stored or logged in clear. */
@Component
public class Secrets {
  private static final Pattern PIN = Pattern.compile("\\d{4,8}");
  private static final SecureRandom random = new SecureRandom();

  private final Argon2PasswordEncoder argon =
      Argon2PasswordEncoder.defaultsForSpringSecurity_v5_8();
  private final SecretKeySpec pepper;
  private final String nobody;
  // Each check costs 16 MB and some CPU: a flood of attempts must wait its turn.
  private final Semaphore slots = new Semaphore(8);

  public Secrets(ServerSettings settings) {
    pepper = new SecretKeySpec(settings.pepper().getBytes(StandardCharsets.UTF_8), "HmacSHA256");
    nobody = hash(token());
  }

  /** Argon2id over HMAC(pepper, secret). */
  public String hash(String secret) {
    return argon.encode(peppered(secret));
  }

  /**
   * Checks a secret. With no hash (unknown account) it does the same work, so
   * the answer's delay does not tell which accounts exist.
   */
  public boolean matches(String secret, String hash) {
    slots.acquireUninterruptibly();
    try {
      var ok = argon.matches(peppered(secret), hash == null ? nobody : hash);
      return ok && hash != null;
    } finally {
      slots.release();
    }
  }

  private String peppered(String secret) {
    try {
      var mac = Mac.getInstance("HmacSHA256");
      mac.init(pepper);
      return Base64.getEncoder()
          .encodeToString(mac.doFinal(secret.getBytes(StandardCharsets.UTF_8)));
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException(e);
    }
  }

  /** A new random token (256 bits). */
  public static String token() {
    var b = new byte[32];
    random.nextBytes(b);
    return Base64.getUrlEncoder().withoutPadding().encodeToString(b);
  }

  /** What the database keeps of a token: useless to whoever steals it. */
  public static String fingerprint(String token) {
    try {
      return HexFormat.of()
          .formatHex(
              MessageDigest.getInstance("SHA-256")
                  .digest(token.getBytes(StandardCharsets.UTF_8)));
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException(e);
    }
  }

  public static void checkPassword(String password) {
    if (password == null || password.length() < 10 || password.length() > 200) {
      throw ApiException.invalid("weak-password");
    }
  }

  public static void checkPin(String pin) {
    if (pin == null
        || !PIN.matcher(pin).matches()
        || pin.chars().distinct().count() == 1
        || "0123456789".contains(pin)
        || "9876543210".contains(pin)) {
      throw ApiException.invalid("weak-pin");
    }
  }
}
