package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;

class RenewalContactServiceTest {
  @Test
  void blankOrNullClearsTheNumber() {
    assertNull(RenewalContactService.normalized(null));
    assertNull(RenewalContactService.normalized(""));
    assertNull(RenewalContactService.normalized("   "));
  }

  @Test
  void typedFormsBecomeE164() {
    assertEquals("+963944123456", RenewalContactService.normalized("+963 944 123 456"));
    assertEquals("+963944123456", RenewalContactService.normalized("00963-944-123-456"));
    assertEquals("+963944123456", RenewalContactService.normalized(" (+963) 944.123.456 "));
  }

  @Test
  void aNumberWithoutACountryCodeIsSyrian() {
    for (String typed : new String[] {"0944123456", "944123456", "963944123456", "0944 123 456"})
      assertEquals("+963944123456", RenewalContactService.normalized(typed), typed);
  }

  @Test
  void aNumberWithoutCountryOrOutsideItsPlanIsRefused() {
    for (String bad : new String[] {"2025550101", "0944123", "+963 12", "+0963944123456", "+963944123456x", "phone"})
      assertThrows(IllegalArgumentException.class, () -> RenewalContactService.normalized(bad), bad);
  }
}
