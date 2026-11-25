package com.jovx.api.security.api;

import java.util.UUID;

/** Lets a module avoid writing new personal data for a deleted account. */
public interface ErasedAccounts {
    /**
     * Call inside the transaction that will write. It waits for a deletion that is erasing the account,
     * and a later erasure waits for this transaction, so the answer holds until it ends.
     */
    boolean erased(UUID account);
}
