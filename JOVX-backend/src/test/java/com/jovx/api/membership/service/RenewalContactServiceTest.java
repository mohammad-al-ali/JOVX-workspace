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
  void aNumberWithoutCountryOrOutsideItsPlanIsRefused() {
    for (String bad : new String[] {"0944123456", "+963 12", "+0963944123456", "+963944123456x", "phone"})
      assertThrows(IllegalArgumentException.class, () -> RenewalContactService.normalized(bad), bad);
  }
}
