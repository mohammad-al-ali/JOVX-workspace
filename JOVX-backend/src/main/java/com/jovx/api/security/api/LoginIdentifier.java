package com.jovx.api.security.api;

import java.util.Optional;
import java.util.UUID;

/**
 * Lets an owning business module accept a sign-in identifier other than the phone number
 * (for example a member number). Security never reads that module's tables.
 */
public interface LoginIdentifier {
    /** The account this identifier belongs to, or empty when it is not one of this module's identifiers. */
    Optional<UUID> accountFor(String identifier);
}
