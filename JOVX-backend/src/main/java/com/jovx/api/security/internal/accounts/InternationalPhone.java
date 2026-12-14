package com.jovx.api.security.internal.accounts;

import com.google.i18n.phonenumbers.NumberParseException;
import com.google.i18n.phonenumbers.PhoneNumberUtil;

/**
 * Canonical identity key (E.164). Every phone a person types goes through here, and this file is the only
 * place the typing rules live:
 * <ul>
 *   <li>A number with a country code ({@code +...} or {@code 00...}) is read as that country's number.</li>
 *   <li>A number without one is a Syrian number: {@code 0999852741}, {@code 999852741} and
 *       {@code 963999852741} all mean {@code +963999852741}.</li>
 *   <li>A non-Syrian number must carry its country code with {@code +} or {@code 00}; typed without it
 *       the number is refused unless it happens to be a valid Syrian number.</li>
 * </ul>
 * Either way the result must be a valid number of its numbering plan. The country is never taken from the
 * host or from the user's locale.
 */
public final class InternationalPhone {
    /**
     * The country of a number typed without a country code. Owner decision of 2026-12-14; this file is the
     * only place the rule lives.
     */
    static final String DEFAULT_REGION = "SY";
    private static final PhoneNumberUtil PHONES = PhoneNumberUtil.getInstance();

    private InternationalPhone() { }

    public static String normalize(String input) {
        if (input == null || input.isBlank() || input.length() > 64) throw invalid();
        var digits = new StringBuilder();
        for (int i = 0; i < input.length(); i++) {
            char c = input.charAt(i);
            int digit = Character.digit(c, 10);
            if (digit >= 0) digits.append(digit);
            else if (c == '+') digits.append(c);
            // Direction marks, zero-width characters and the like come along with a pasted number; they carry no digit.
            else if (Character.getType(c) == Character.FORMAT) continue;
            else if (!(Character.isWhitespace(c) || Character.isSpaceChar(c) || c == '-' || c == '(' || c == ')' || c == '.')) throw invalid();
        }
        String value = digits.toString();
        if (value.startsWith("00")) value = "+" + value.substring(2);
        boolean withCountryCode = value.startsWith("+");
        // With a country code the library reads the code itself; without one it reads the Syrian national
        // format (trunk 0, or the Syrian code 963 typed without +).
        if (!value.matches(withCountryCode ? "\\+[1-9][0-9]{1,14}" : "[0-9]{1,15}")) throw invalid();
        try {
            var number = PHONES.parse(value, withCountryCode ? "ZZ" : DEFAULT_REGION);
            if (number.hasExtension() || !PHONES.isValidNumber(number)) throw invalid();
            // Cannot fail today (the library only strips the default region's own code). It stays so that changing
            // DEFAULT_REGION or the parsing can never let another country through without a country code.
            if (!withCountryCode && number.getCountryCode() != PHONES.getCountryCodeForRegion(DEFAULT_REGION)) throw invalid();
            return PHONES.format(number, PhoneNumberUtil.PhoneNumberFormat.E164);
        } catch (NumberParseException ex) {
            throw invalid();
        }
    }

    private static InvalidPhoneNumber invalid() {
        return new InvalidPhoneNumber();
    }

    /** Safe machine-readable distinction; never includes the supplied number. */
    public static final class InvalidPhoneNumber extends IllegalArgumentException {
        private InvalidPhoneNumber() {
            super("A phone number valid for its numbering plan is required: with a country code, or a Syrian number");
        }
    }
}
