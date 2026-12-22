package mr.smartsecretariat.directory;

import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.security.Role;

@Table("people")
public record Person(
    String id,
    String fullName,
    String titleFr,
    String titleAr,
    String categoryId,
    Role role,
    String directorateId,
    String photoUrl,
    String office,
    String extension,
    boolean canBeSummoned,
    boolean active,
    long version) {}
