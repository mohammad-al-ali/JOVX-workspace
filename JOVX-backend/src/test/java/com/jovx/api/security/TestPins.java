package com.jovx.api.security;

import com.jovx.api.security.internal.accounts.WeakPins;

/**
 * The PINs tests use. The weak list lives only in {@link WeakPins}; nothing here repeats it. A test that needs a
 * weak PIN asks {@link #weakPin()}; a test that needs an acceptable one uses an {@code OK_PIN} constant, and
 * this class fails when loaded if one of them has been added to the list.
 */
public final class TestPins {
    public static final String OK_PIN = acceptable("OK_PIN", "048291");
    public static final String OK_PIN_2 = acceptable("OK_PIN_2", "135790");
    public static final String OK_PIN_3 = acceptable("OK_PIN_3", "739104");
    public static final String OK_PIN_4 = acceptable("OK_PIN_4", "553311");
    public static final String OK_PIN_5 = acceptable("OK_PIN_5", "246801");
    public static final String OK_PIN_6 = acceptable("OK_PIN_6", "246802");
    public static final String OK_PIN_7 = acceptable("OK_PIN_7", "555666");
    public static final String OK_PIN_8 = acceptable("OK_PIN_8", "222333");
    public static final String OK_PIN_9 = acceptable("OK_PIN_9", "112233");

    private TestPins() { }

    /** A PIN the server refuses as weak: the first entry of the list in sorted order. */
    public static String weakPin() {
        return WeakPins.all().stream().sorted().findFirst()
            .orElseThrow(() -> new IllegalStateException("WeakPins is empty: tests that need a weak PIN cannot run"));
    }

    private static String acceptable(String constant, String pin) {
        if (WeakPins.isWeak(pin))
            throw new IllegalStateException("Test constant TestPins." + constant + " (" + pin + ") is now on the weak-PIN"
                + " list in WeakPins.java. Change its value in TestPins.java to a six-digit PIN that is not on the list.");
        return pin;
    }
}
