package mr.smartsecretariat.security;

import mr.smartsecretariat.common.ApiException;

/**
 * The signed-in person, read again from the database at every request: a role
 * taken away stops working at once. Each action asks this object for the
 * right it needs; a refusal is always a 403.
 */
public record User(
    String uid,
    String personId,
    String displayName,
    String initials,
    Role role,
    String directorateId,
    String sessionId,
    String deviceId) {

  /** The head of [office], its secretary, or the super-admin. */
  public boolean inCabinet(Office office) {
    return role == Role.superAdmin || role.office() == office;
  }

  /** Receives visitors for [office]: its secretary, the reception, the super-admin. */
  public boolean receivesFor(Office office) {
    return role == Role.superAdmin
        || role == Role.reception
        || (role.isDesk() && role.office() == office);
  }

  public boolean isPerson(String id) {
    return personId != null && personId.equals(id);
  }

  /** The voice line that rings on this account's devices, or null. */
  public String line() {
    return role.isDesk() ? role.office().deskLine() : personId;
  }

  public void mustBeInCabinet(Office office) {
    must(inCabinet(office));
  }

  /** The secretary of [office] (or the super-admin). */
  public void mustRunDesk(Office office) {
    must(role == Role.superAdmin || (role.isDesk() && role.office() == office));
  }

  public void mustHead(Office office) {
    must(role.isPrincipal() && role.office() == office);
  }

  public void mustReceiveFor(Office office) {
    must(receivesFor(office));
  }

  public void mustManageDirectory() {
    must(role.managesDirectory());
  }

  public void mustBeSuperAdmin() {
    must(role == Role.superAdmin);
  }

  public void mustBePerson(String id) {
    must(isPerson(id));
  }

  public static void must(boolean allowed) {
    if (!allowed) throw ApiException.forbidden();
  }
}
