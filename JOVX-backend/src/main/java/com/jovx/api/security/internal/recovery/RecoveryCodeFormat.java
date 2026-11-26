package com.jovx.api.security.internal.recovery;

import java.security.SecureRandom;
import java.util.Locale;
import java.util.regex.Pattern;

/** The shape of a recovery code, {@code RC-XXXX-XXXX-XXXX}. */
final class RecoveryCodeFormat {
    /** A-Z and 0-9 without the look-alikes 0/O and 1/I/L: 31 symbols, about 59 bits for 12 of them. */
    static final String ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
    private static final int LENGTH = 12;
    private static final int MAX_TYPED = 64;
    private static final Pattern SEPARATORS = Pattern.compile("[\\s\\p{Z}-]+");
    private static final Pattern PAYLOAD = Pattern.compile("[A-Z0-9]{" + LENGTH + "}");

    private RecoveryCodeFormat() { }

    /** {@code nextInt(bound)} rejects out-of-range draws, so every symbol is equally likely. */
    static String generate(SecureRandom random) {
        var payload = new StringBuilder(LENGTH);
        for (int i = 0; i < LENGTH; i++) payload.append(ALPHABET.charAt(random.nextInt(ALPHABET.length())));
        return grouped(payload.toString());
    }

    /**
     * The canonical form of what a person typed, accepting any case, spaces, dashes and an omitted
     * {@code RC} prefix as the app does; null when it cannot be a code.
     */
    static String normalize(String typed) {
        if (typed == null || typed.length() > MAX_TYPED) return null;
        String compact = SEPARATORS.matcher(typed).replaceAll("").toUpperCase(Locale.ROOT);
        if (compact.length() == LENGTH + 2 && compact.startsWith("RC")) compact = compact.substring(2);
        return PAYLOAD.matcher(compact).matches() ? grouped(compact) : null;
    }

    private static String grouped(String payload) {
        return "RC-" + payload.substring(0, 4) + "-" + payload.substring(4, 8) + "-" + payload.substring(8);
    }
}
