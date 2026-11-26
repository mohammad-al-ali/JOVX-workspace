package com.jovx.api.security.internal.recovery;

import static org.junit.jupiter.api.Assertions.*;

import java.security.SecureRandom;
import java.util.*;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;

class RecoveryCodeFormatTest {
  /** The pattern the Member app validates against. */
  private static final Pattern APP = Pattern.compile("^RC-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$");

  @Test
  void theAlphabetHasNoLookAlikesAndNoRepeats() {
    String alphabet = RecoveryCodeFormat.ALPHABET;
    assertEquals(31, alphabet.length());
    assertEquals(31, alphabet.chars().distinct().count());
    assertTrue(alphabet.matches("[A-Z0-9]+"));
    for (char confusing : "0O1IL".toCharArray()) assertEquals(-1, alphabet.indexOf(confusing), "" + confusing);
  }

  @Test
  void generatedCodesMatchTheAppAndUseEverySymbol() {
    var random = new SecureRandom();
    var codes = new HashSet<String>();
    var counts = new HashMap<Character, Integer>();
    for (int i = 0; i < 5000; i++) {
      String code = RecoveryCodeFormat.generate(random);
      assertTrue(APP.matcher(code).matches(), code);
      assertEquals(code, RecoveryCodeFormat.normalize(code));
      codes.add(code);
      code.substring(3).replace("-", "").chars().forEach(c -> counts.merge((char) c, 1, Integer::sum));
    }
    assertEquals(5000, codes.size());
    assertEquals(31, counts.size());
    // 60000 draws, about 1935 each: a very wide band that only a broken or biased draw leaves.
    counts.values().forEach(n -> assertTrue(n > 1600 && n < 2300, counts.toString()));
  }

  @Test
  void typingIsForgivingAsInTheApp() {
    for (String typed : List.of("RC-ABCD-EFGH-JKMN", "rc-abcd-efgh-jkmn", "  RC ABCD EFGH JKMN ", "RCABCDEFGHJKMN",
        "ABCDEFGHJKMN", "abcd-efgh-jkmn", "R C - A B C D - E F G H - J K M N", "RC--ABCDEFGH--JKMN",
        "RC-ABCD EFGH\tJKMN\n"))
      assertEquals("RC-ABCD-EFGH-JKMN", RecoveryCodeFormat.normalize(typed), typed);
    // Twelve symbols that happen to start with RC are the payload, not a prefix.
    assertEquals("RC-RCAB-CDEF-GHJK", RecoveryCodeFormat.normalize("RCABCDEFGHJK"));
    assertEquals("RC-RCAB-CDEF-GHJK", RecoveryCodeFormat.normalize("RC-RCAB-CDEF-GHJK"));
  }

  @Test
  void anythingElseIsNotACode() {
    for (String typed : Arrays.asList(null, "", "RC-", "RC-ABCD-EFGH-JKM", "RC-ABCD-EFGH-JKMNP", "XX-ABCD-EFGH-JKMN",
        "RC-ABCD_EFGH_JKMN", "RC-ABCD-EFGH-JKM!", "رمز", "A".repeat(65), " ".repeat(60) + "ABCDEFGHJKMN"))
      assertNull(RecoveryCodeFormat.normalize(typed), typed);
  }
}
