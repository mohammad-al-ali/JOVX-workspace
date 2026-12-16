package com.jovx.api.partners.model;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;
import org.junit.jupiter.api.Test;

/** The partner's contact phone is checked and stored by the security module's one phone rule (owner decision 2026-12-16). */
class PartnerContactPhoneTest {
  @Test
  void aLocalSyrianNumberBecomesE164WithOrWithoutTheTrunkZero() {
    for (String typed : List.of("0944123456", "944123456", "963944123456", "0944 123 456", "(0944) 123-456", "0944.123.456"))
      assertEquals("+963944123456", PartnerContactPhone.normalize(typed), typed);
  }

  @Test
  void anInternationalNumberKeepsItsCountry() {
    for (String typed : List.of("+963 944 123 456", "+963-944-123-456", "00963944123456", "00 963 944 123 456"))
      assertEquals("+963944123456", PartnerContactPhone.normalize(typed), typed);
    assertEquals("+201001234567", PartnerContactPhone.normalize("+20 100 123 4567"));
    assertEquals("+201001234567", PartnerContactPhone.normalize("0020 100 123 4567"));
  }

  @Test
  void aNumberThatIsNotValidIsRefused() {
    for (String typed : List.of("ask at the till", "123", "+963 12", "0944 12", "00", "+", "0944123456 ext 5",
        "2025550123", "+1 000 000 0000", "9".repeat(65)))
      assertThrows(IllegalArgumentException.class, () -> PartnerContactPhone.normalize(typed), typed);
  }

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
