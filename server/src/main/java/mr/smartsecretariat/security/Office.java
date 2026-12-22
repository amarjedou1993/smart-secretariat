package mr.smartsecretariat.security;

/** The Minister's office and the Secretary General's. Records carry it as hostId. */
public enum Office {
  minister,
  sg;

  public Role principal() {
    return this == sg ? Role.secretaryGeneral : Role.minister;
  }

  public Role desk() {
    return this == sg ? Role.sgSecretariat : Role.secretariat;
  }

  /** The line that rings at this office's secretariat. */
  public String deskLine() {
    return "desk-" + name();
  }
}
