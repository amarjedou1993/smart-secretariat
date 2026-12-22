package mr.smartsecretariat.security;

import jakarta.validation.constraints.NotNull;

/** A permission, for one office. */
public record Grant(@NotNull Permission permission, @NotNull Office hostId) {}
