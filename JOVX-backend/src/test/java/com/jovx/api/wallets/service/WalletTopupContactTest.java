package com.jovx.api.wallets.service;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;

class WalletTopupContactTest {
  @Test
  void blankOrNullClearsTheNumber() {
    assertNull(WalletService.normalizedPhone(null));
    assertNull(WalletService.normalizedPhone(""));
    assertNull(WalletService.normalizedPhone("   "));
  }

  @Test
  void typedFormsBecomeE164() {
    assertEquals("+963944123456", WalletService.normalizedPhone("+963 944 123 456"));
    assertEquals("+963944123456", WalletService.normalizedPhone("00963-944-123-456"));
  }

  @Test
  void aNumberWithoutACountryCodeIsSyrian() {
    for (String typed : new String[] {"0944123456", "944123456", "963944123456"})
      assertEquals("+963944123456", WalletService.normalizedPhone(typed), typed);
  }

  @Test
  void anInvalidNumberIsRefused() {
    for (String bad : new String[] {"2025550101", "0944123", "+963 12", "phone"})
      assertThrows(IllegalArgumentException.class, () -> WalletService.normalizedPhone(bad), bad);
  }
}
