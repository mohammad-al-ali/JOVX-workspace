package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

class InternationalPhoneTest {
    @ParameterizedTest
    @ValueSource(strings = {"+12025550101", "+1 (202) 555-0101", "0012025550101", "+١٢٠٢٥٥٥٠١٠١", " +۱۲۰۲۵۵۵۰۱۰۱ ", "+1\u00a0202.555.0101"})
    void equivalentInternationalInputsResolveToOneKey(String input) {
        assertEquals("+12025550101", InternationalPhone.normalize(input));
    }

    /** R1 to R3: one Syrian mobile number, every way a member types it. */
    @ParameterizedTest
    @ValueSource(strings = {"+963999852741", "00963999852741", "0999852741", "999852741", "963999852741",
        "+963 999 852 741", "+963-999-852-741", "00 963 999 852 741", "0999 852 741", "099-985-2741", "(099) 985.2741",
        "999 852 741", "963 999 852 741", " 0999852741 ", "0999852741\u00a0", "+٩٦٣٩٩٩٨٥٢٧٤١", "٠٩٩٩٨٥٢٧٤١", "٩٩٩٨٥٢٧٤١",
        "۰۹۹۹۸۵۲۷۴۱", "٩٦٣٩٩٩٨٥٢٧٤١", "٠٠٩٦٣٩٩٩٨٥٢٧٤١"})
    void everySpellingOfOneSyrianMobileResolvesToOneKey(String input) {
        assertEquals("+963999852741", InternationalPhone.normalize(input));
    }

    @ParameterizedTest
    @CsvSource({"0112345678,+963112345678", "112345678,+963112345678", "963112345678,+963112345678",
        "+963112345678,+963112345678", "011 234 5678,+963112345678", "021 2345678,+96321 2345678"})
    void syrianLandlineInNationalFormatIsAccepted(String typed, String key) {
        assertEquals(key.replace(" ", ""), InternationalPhone.normalize(typed));
    }

    /** R1: a number typed with a country code is read as before, whatever the country. */
    @ParameterizedTest
    @CsvSource({"+971501234567,+971501234567", "00971501234567,+971501234567", "+971 50 123 4567,+971501234567",
        "+44 20 7946 0018,+442079460018", "0044 20 7946 0018,+442079460018", "+12025550101,+12025550101"})
    void foreignNumbersWithACountryCodeAreUnchanged(String typed, String key) {
        assertEquals(key, InternationalPhone.normalize(typed));
    }

    @ParameterizedTest
    @ValueSource(strings = {"2025550101", "", "+99912345678", "+12025550101 ext 5", "+1-800-FLOWERS",
        "call +12025550101", "+12025550101;5", "++12025550101", "+00012345", "+12025550101111111111"})
    void ambiguousOrInvalidInputsAreRejectedWithoutGuessingCountry(String input) {
        assertThrows(IllegalArgumentException.class, () -> InternationalPhone.normalize(input));
    }

    /** R4: a foreign national number without its country code is not a valid Syrian number. */
    @ParameterizedTest
    @ValueSource(strings = {"2025550101", "12025550101", "971501234567", "07946 018",
        "02079460018", "2079460018", "442079460018", "9715012345678"})
    void foreignNumberWithoutCountryCodeIsRefused(String input) {
        assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize(input));
    }

    @ParameterizedTest
    @ValueSource(strings = {
        // too short
        "0", "00", "0999", "09998527", "99985274", "9", "963", "963999", "+963", "+9639", "+96399985274",
        // too long
        "09998527411", "9998527411", "9639998527411", "0963999852741111", "+9639998527411", "009639998527411",
        // trunk 0 typed together with the country code
        "0963999852741", "+96309998527411",
        // not a valid Syrian number: unassigned leading digits
        "0599985274", "0099985274", "0000000000", "000000000",
        // characters that are not part of a number
        "0999852741x", "0999852741 ext 5", "0999852741;5", "09998-FLOWERS", "+963999852741+", "0999+852741", "999852741+",
        "٠٩٩٩٨٥٢٧٤١a", "0999852741\u0000", "JVX-000042", "JVX 42", "٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١٠٩٩٩٨٥٢٧٤١"})
    void invalidLocalNumbersAreRefused(String input) {
        assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize(input));
    }

    /** Unchanged by the rule: with a country code the library drops a trunk 0 typed after it, as before. */
    @ParameterizedTest
    @ValueSource(strings = {"+9630999852741", "00963 0999852741"})
    void trunkZeroAfterTheCountryCodeIsStillDropped(String input) {
        assertEquals("+963999852741", InternationalPhone.normalize(input));
    }

    /**
     * Open case, reported to the owner: a number typed without a country code that is valid in Syria is
     * Syrian even when it is also a national number elsewhere (here the UAE mobile 50 123 4567).
     */
    @ParameterizedTest
    @CsvSource({"501234567,+963501234567", "0501234567,+963501234567"})
    void aForeignNationalNumberThatIsAlsoAValidSyrianNumberIsReadAsSyrian(String typed, String key) {
        assertEquals(key, InternationalPhone.normalize(typed));
        assertEquals("+971501234567", InternationalPhone.normalize("+971501234567"));
    }

    /** Direction marks and other format characters ride along when a number is pasted; they never change the number. */
    @ParameterizedTest
    @ValueSource(strings = {"\u200f0999852741", "0999852741\u200f", "099985\u200e2741", "\u202a0999852741\u202c",
        "\u2066999852741\u2069", "\u200f+963999852741", "+963999852741\u200e", "+963\u200f999\u200e852741", "\u202b+963 999 852 741\u202c",
        "00963999852741\u200f", "\u200b0999852741", "\ufeff0999852741", "\u202d0999852741\u202e", "\u200f٠٩٩٩٨٥٢٧٤١\u200f", "963999852741\u200e"})
    void invisibleFormatCharactersAreIgnored(String input) {
        assertEquals("+963999852741", InternationalPhone.normalize(input));
    }

    @ParameterizedTest
    @ValueSource(strings = {"\u200f", "\u200e\u200f\u202a\u202c", "\u200b\ufeff", "\u2066\u2069 \u200f"})
    void aStringOfOnlyInvisibleCharactersIsRefused(String input) {
        assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize(input));
    }

    @Test void theLengthCapCountsTheRawInputIncludingInvisibleCharacters() {
        String padded = "0999852741" + "\u200f".repeat(54);
        assertEquals(64, padded.length());
        assertEquals("+963999852741", InternationalPhone.normalize(padded));
        assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize(padded + "\u200f"));
    }

    @Test void blankAndOverLongInputsAreRefused() {
        assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize("   "));
        assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize("0".repeat(65)));
        assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize("0999852741" + " ".repeat(60)));
    }

    @Test void nullIsRejectedAndCanonicalizationIsIdempotent() {
        assertThrows(IllegalArgumentException.class, () -> InternationalPhone.normalize(null));
        String canonical = InternationalPhone.normalize("+44 20 7946 0018");
        assertEquals(canonical, InternationalPhone.normalize(canonical));
        String local = InternationalPhone.normalize("0999852741");
        assertEquals(local, InternationalPhone.normalize(local));
    }

    @Test void theErrorNeverCarriesTheTypedNumber() {
        var ex = assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> InternationalPhone.normalize("0599985274"));
        assertFalse(ex.getMessage().contains("0599985274"));
    }
}
