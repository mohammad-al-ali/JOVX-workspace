package com.jovx.api.security.api;

import java.util.UUID;

/** Whether a sign-in still stands, for something a module tied to it that outlives the access token. */
public interface SessionStanding {
    /**
     * True once the session was signed out or replaced by a new sign-in, the PIN changed since, or the account
     * may no longer sign in; also for an unknown session or one of another account. A session that only
     * reached its normal end is NOT ended: nobody withdrew it. Reads without locking, inside or outside a
     * transaction.
     */
    boolean ended(UUID accountId, UUID sessionId);
}
