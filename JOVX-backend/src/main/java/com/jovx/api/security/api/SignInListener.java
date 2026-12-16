package com.jovx.api.security.api;

import java.util.UUID;

/**
 * Implemented by modules that keep something for a signed-in phone. Signing in ends every earlier session of the
 * account, so whatever those phones left behind ends with them.
 */
public interface SignInListener {
    /**
     * Runs inside the sign-in's transaction, after the earlier sessions ended. Must not call back into security.
     * A failure aborts the sign-in: the database transaction cannot continue after a failed statement, so the
     * revocation and what the listener removes stay together.
     */
    void signedIn(UUID accountId);
}
