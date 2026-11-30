package com.jovx.api.security.api;

import java.time.Instant;
import java.util.UUID;

/**
 * Trusted module API for FAMILY_MEMBER accounts: sign-in accounts a card holder creates for the family.
 * The caller owns the transaction and decides who may create or close one.
 */
public interface FamilyAccounts {
    /**
     * An ACTIVE account that signs in with the phone and this PIN.
     *
     * @throws PhoneAlreadyRegistered when any account already uses the phone
     */
    UUID create(String name, String phone, String pin);

    /** True when the normalized phone equals the account's sign-in phone; false for a malformed phone. */
    boolean phoneMatches(UUID account, String phone);

    /**
     * Replaces the PIN of a not yet closed FAMILY_MEMBER account, clears its lockout and revokes every
     * session. For the card holder, when the family member forgot the PIN.
     */
    void resetPin(UUID account, String pin, Instant now);

    /**
     * Revokes every session, removes the name, phone (released for reuse) and credential, and marks the
     * account deleted for good. Refuses anything but a not yet deleted FAMILY_MEMBER account.
     */
    void close(UUID account, Instant now);

    final class PhoneAlreadyRegistered extends RuntimeException {
        public PhoneAlreadyRegistered() { super("Phone already registered"); }
    }
}
