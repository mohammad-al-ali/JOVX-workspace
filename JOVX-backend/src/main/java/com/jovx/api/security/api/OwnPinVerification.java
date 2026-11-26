package com.jovx.api.security.api;

import java.util.UUID;

/**
 * Confirms the signed-in account's current PIN before a sensitive action. It shares the login lockout
 * counter and audit.
 *
 * <p>Must be called outside any transaction: it runs its own, so a wrong attempt stays counted although
 * the call fails. The caller then re-checks the session inside its own transaction.
 */
public interface OwnPinVerification {
    /**
     * Returns when the PIN is right. Otherwise fails with the API errors CURRENT_PIN_INCORRECT (400),
     * ACCOUNT_LOCKED (423, also for a right PIN while locked) or INVALID_CREDENTIALS (401, unusable session).
     */
    void verifyOwnPin(UUID accountId, UUID sessionId, String pin);
}
