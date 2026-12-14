package com.jovx.api.security.api;

import java.time.Instant;
import java.util.*;

/** Read-only account facts for business modules; never exposes PIN hashes or session data. */
public interface AccountDirectory {
    Map<UUID, AccountSummary> summaries(Collection<UUID> accountIds);

    /** Accounts of one role whose name contains the text or whose phone contains its digits (>=3). */
    List<UUID> search(String role, String text, int limit);

    /**
     * As {@link #search} without the cap: every non-deleted account of the role that matches. A caller that pages
     * its own table by identity text needs the whole set, because a capped list would silently hide matches.
     */
    Set<UUID> searchAll(String role, String text);

    /** Accounts of the role that are still PENDING: the account exists but its owner has not yet set a first PIN. */
    Set<UUID> pending(String role);

    /** A deleted account (status DELETED) has a placeholder name and a null phone. */
    record AccountSummary(UUID id, String name, String phone, String status, Instant createdAt) {
        @Override public String toString() { return "AccountSummary[id=" + id + ", redacted]"; }
    }
}
