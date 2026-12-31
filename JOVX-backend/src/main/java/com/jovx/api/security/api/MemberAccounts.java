package com.jovx.api.security.api;

import java.util.Optional;
import java.util.UUID;

/**
 * Trusted module API for MEMBER accounts. The caller owns the use-case transaction and
 * enforces administrative authorization. A member account is created PENDING without a
 * usable PIN, together with the recovery code printed with its card; it becomes ACTIVE only when the
 * member sets a PIN through the card claim.
 */
public interface MemberAccounts {
    /**
     * Checks and hashes the code the seller typed. Hashing is slow: call it before the transaction.
     *
     * @throws InvalidRecoveryCode when what was typed cannot be a recovery code.
     */
    PrintedRecoveryCode printedRecoveryCode(String typed);

    /**
     * recoveryCode is null when none was typed at the sale: {@link #claim} then issues one.
     *
     * @throws PhoneAlreadyRegistered when any account already uses the phone.
     */
    UUID createUnclaimed(String name, String phone, PrintedRecoveryCode recoveryCode);

    /** True while the account is a MEMBER that has never set a PIN. */
    boolean unclaimed(UUID account);

    /** True when the normalized phone equals the account's login phone. */
    boolean phoneMatches(UUID account, String phone);

    /** True when what was typed is the account's recovery code. Slow: one hash comparison. */
    boolean recoveryCodeMatches(UUID account, String typed);

    /**
     * Sets the first PIN and activates. The account keeps the code printed with its card, and the answer is
     * empty. Only an account sold before cards carried a code gets one issued here, which only this answer
     * ever contains. Refuses an account that already has a PIN.
     */
    Optional<IssuedRecoveryCode> claim(UUID account, String pin);

    /**
     * Changes the name and the login phone of a member that is not deleted.
     *
     * @throws PhoneAlreadyRegistered when another account uses the phone.
     */
    void updateIdentity(UUID account, String name, String phone);

    /** Stores the code printed with a new card in place of any earlier one. */
    void replaceRecoveryCode(UUID account, PrintedRecoveryCode recoveryCode);

    /** Administrative reset: replaces the PIN, clears lockout, revokes every session and the recovery code. */
    void resetPin(UUID account, String pin);

    final class PhoneAlreadyRegistered extends RuntimeException {
        public PhoneAlreadyRegistered() { super("Phone already registered"); }
    }

    final class InvalidRecoveryCode extends RuntimeException {
        public InvalidRecoveryCode() { super("Not a recovery code"); }
    }
}
