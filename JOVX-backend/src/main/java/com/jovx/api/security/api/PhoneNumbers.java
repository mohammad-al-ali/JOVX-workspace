package com.jovx.api.security.api;

import com.jovx.api.security.internal.accounts.InternationalPhone;

/**
 * The one phone-number rule, for modules that store a contact number (not a sign-in identity).
 * A number that is not valid for its numbering plan answers 400 INVALID_PHONE_NUMBER.
 */
public final class PhoneNumbers {
    private PhoneNumbers() { }

    /**
     * E.164 form ({@code +9639…}); spaces, dashes, brackets, dots and a leading {@code 00} are accepted.
     * A number typed without a country code is a Syrian number (owner decision 2026-12-14).
     */
    public static String normalize(String input) {
        return InternationalPhone.normalize(input);
    }
}
