package com.jovx.api.security.api;

import java.util.UUID;

/**
 * Sign-in of a MEMBER through the printed card. The membership module resolves the card to the account it
 * is assigned to; this module does everything a sign-in by phone does, with the same code: role, account
 * status and eligibility checks, the same PIN lockout counter ({@code failed_pin_attempts}, {@code locked_until}),
 * the same session and token issuance. The audit events carry a {@code _CARD} suffix so the trail shows how
 * the member came in.
 *
 * <p>Must be called outside any transaction: it runs its own, so a wrong PIN stays counted although the call
 * fails.
 */
public interface CardSignIn {
    /**
     * Signs the account in with its PIN. Only a MEMBER account signs in with a card: any other role (family
     * account, partner, staff) fails like an unknown card, with no PIN check and nothing counted. Fails with the API errors INVALID_CREDENTIALS (401: wrong PIN, no
     * such account, wrong role or status, not eligible) or ACCOUNT_LOCKED (423, also for a right PIN while
     * locked; the lock is the same as the one phone sign-in sets).
     */
    LoginResult signInWithCard(UUID accountId, String pin);

    /**
     * There is no account to sign in (unknown card, card without a member, account never activated): spends
     * the same PIN check as a real attempt, so the answer takes as long, then always fails with
     * INVALID_CREDENTIALS (401), the failure an unknown phone gets. Counts nothing. Never returns normally; the
     * return type only lets a caller write {@code return signIn.rejectUnknownCard(pin)}.
     */
    LoginResult rejectUnknownCard(String pin);
}
