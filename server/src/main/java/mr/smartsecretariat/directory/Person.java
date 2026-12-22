package mr.smartsecretariat.directory;

import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Role;

/** attachedTo: the office an adviser or a chargé de mission works for. */
@Table("people")
public record Person(
    String id,
    String fullName,
    String titleFr,
    String titleAr,
    String categoryId,
    Role role,
    String directorateId,
    Office attachedTo,
    String photoUrl,
    String office,
    String extension,
    boolean canBeSummoned,
    boolean active,
    long version) {}
