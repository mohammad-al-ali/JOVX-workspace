package com.jovx.api.security.api;

/**
 * The recovery code printed with a card, as the seller typed it, already hashed: the clear text is not kept.
 * Made by {@link MemberAccounts#printedRecoveryCode} only. {@code toString} never contains the hash.
 */
public record PrintedRecoveryCode(String hash) {
    @Override public String toString() { return "PrintedRecoveryCode[redacted]"; }
}
