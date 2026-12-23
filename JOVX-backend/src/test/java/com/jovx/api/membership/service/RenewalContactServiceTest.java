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
}
