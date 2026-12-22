package mr.smartsecretariat.security;

import java.util.Set;

/**
 * What a signed-in person is allowed to do. The names are the ones the apps
 * and the database use, which is why they are not in capitals (as in every
 * enum of this server).
 */
public enum Role {
  minister,
  secretariat,
  reception,
  secretaryGeneral,
  director,
  deputyDirector,
  adviser,
  chargeDeMission,
  superAdmin,
  /** The Secretary General's own secretary. */
  sgSecretariat,
  /** The lobby's TV: sees the wall screen and nothing else. */
  wallScreen,
  /** "Directeur de Cabinet": coordinates the Minister's office. */
  cabinetDirector;

  private static final Set<Role> STAFF =
      Set.of(
          secretaryGeneral, director, deputyDirector, adviser, chargeDeMission, cabinetDirector);

  /** Heads an office. */
  public boolean isPrincipal() {
    return this == minister || this == secretaryGeneral;
  }

  /** Runs an office day to day. */
  public boolean isDesk() {
    return this == secretariat || this == sgSecretariat;
  }

  /** The office this role belongs to, or null. */
  public Office office() {
    return switch (this) {
      case minister, secretariat -> Office.minister;
      case secretaryGeneral, sgSecretariat -> Office.sg;
      default -> null;
    };
  }

  public boolean isStaff() {
    return STAFF.contains(this);
  }

  public boolean managesDirectory() {
    return this == secretariat || this == superAdmin;
  }
}
