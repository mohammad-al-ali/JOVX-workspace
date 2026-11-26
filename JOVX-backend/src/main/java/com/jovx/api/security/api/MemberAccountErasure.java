package com.jovx.api.security.api;

import java.time.Instant;
import java.util.UUID;

/**
 * Trusted module API for deleting a MEMBER account. The caller owns the transaction and enforces
 * administrative authorization.
 */
public interface MemberAccountErasure {
    /**
     * Holds the account against sign-in and other account commands until the transaction ends, while
     * rows referring to it can still be written. False when it is not a MEMBER account or is already deleted.
     */
    boolean lockForErasure(UUID account);

    /**
     * Revokes every session, removes the name, phone (released for reuse), credential and recovery code,
     * and marks the account deleted for good. Refuses anything but a not yet deleted MEMBER account.
     */
    void erase(UUID account, Instant now);
}
