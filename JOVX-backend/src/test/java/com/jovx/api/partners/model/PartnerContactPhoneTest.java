package com.jovx.api.partners.model;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;
import org.junit.jupiter.api.Test;

/** The partner's contact phone is checked and stored by the security module's one phone rule (owner decision 2026-12-16). */
class PartnerContactPhoneTest {
  @Test
  void nullAndBlankClearTheNumber() {
    assertNull(PartnerContactPhone.normalize(null));
    assertNull(PartnerContactPhone.normalize(""));
    assertNull(PartnerContactPhone.normalize("   "));
    assertNull(PartnerContactPhone.normalize("\t\n"));
  }

  @Test
  void theStoredFormAlwaysMatchesTheColumnCheck() {
    var column = java.util.regex.Pattern.compile("^\\+[1-9][0-9]{1,14}$");
    for (String typed : List.of("0944123456", "00963944123456", "+20 100 123 4567", "+44 7911 123456"))
      assertTrue(column.matcher(PartnerContactPhone.normalize(typed)).matches(), typed);
  }
}
