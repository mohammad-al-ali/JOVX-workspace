package com.jovx.api.security.internal.accounts;

import java.util.Set;

/** The only place the refused PINs are listed; changing this list is a business decision of the owner. */
public final class WeakPins {
    private static final Set<String> REFUSED = Set.of(
        "000000", "111111", "222222", "333333", "444444", "555555", "666666", "777777", "888888", "999999",
        "012345", "123456", "234567", "345678", "456789",
        "987654", "876543", "765432", "654321", "543210");

    private WeakPins() {}

    /** The whole list, read-only: for tests that must not repeat it. Main code asks {@link #isWeak}. */
    public static Set<String> all() {
        return REFUSED;
    }

    /** True when this exact text is on the list; anything else, malformed input and null included, is false. */
    public static boolean isWeak(CharSequence pin) {
        return pin != null && REFUSED.contains(pin.toString());
    }
}
