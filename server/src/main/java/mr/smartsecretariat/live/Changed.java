package mr.smartsecretariat.live;

import java.util.Set;
import java.util.function.Predicate;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.User;

/**
 * "This list changed": says what to read again and to whom, never the
 * content. The apps then ask the API, where the permissions are checked.
 */
public record Changed(String topic, Office hostId, String id, Predicate<User> audience) {

  /** For everyone but the lobby's TV. */
  public static Changed forAll(String topic, String id) {
    return new Changed(topic, null, id, u -> u.role() != Role.wallScreen);
  }

  /** For the office's head and secretary (and the super-admin). */
  public static Changed forCabinet(String topic, Office host, String id) {
    return new Changed(topic, host, id, u -> u.inCabinet(host));
  }

  public static Changed forSuperAdmins(String topic, String id) {
    return new Changed(topic, null, id, u -> u.role() == Role.superAdmin);
  }

  public Changed or(Predicate<User> more) {
    return new Changed(topic, hostId, id, audience.or(more));
  }

  public Changed orPeople(Set<String> personIds) {
    return or(u -> u.personId() != null && personIds.contains(u.personId()));
  }
}
