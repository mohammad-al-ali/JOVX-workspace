package com.jovx.api.security.api;

import java.util.List;
import java.util.UUID;

/** Who in the administration may use a permission, for notices addressed to the people who handle it. */
public interface AdminAudience {
    /**
     * Active accounts that can use {@code permission} now: SUPER_ADMIN and an ADMIN whose role grants it.
     * ADMIN_EMPLOYEE is left out until that role can sign in (AdministrationLoginPolicy). Ordered by id.
     */
    List<UUID> holding(String permission);
}
