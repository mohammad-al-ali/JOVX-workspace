package com.jovx.api.security.api;

import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;

/**
 * The creation policy for a PIN a person chooses, for modules that want to refuse a bad one early (before
 * reading anything). The account commands apply the same policy again as the last line of defence.
 */
public final class PinPolicy {
    private PinPolicy() { }

    /**
     * @throws IllegalArgumentException when the PIN is malformed (the API answers INVALID_REQUEST)
     * @throws WeakPinException when it is well formed but refused as weak (the API answers PIN_TOO_WEAK)
     */
    public static void requireAcceptableForCreation(String pin) {
        SixDigitPinEncoder.validateForCreation(pin);
    }
}
