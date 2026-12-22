package mr.smartsecretariat.security;

/** What the super-admin can entrust to a named person, whatever their role. */
public enum Permission {
  /** Adds missions, ceremonies and protocol events to an office's calendar. */
  protocol,
  /** Uploads the speeches of an office's events. */
  speeches
}
