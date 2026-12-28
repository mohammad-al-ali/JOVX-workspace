package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** The parts of erasing an account that need no database. */
class AccountErasureTest {
  @Test
  void noPinSignsInToAnErasedAccount() {
    assertFalse(new SixDigitPinEncoder().matches("048291", AccountErasure.DELETED_PREFIX + "00"));
  }

  @Test
  void erasureNeedsTheCallersTransaction() {
    var erasure = new AccountErasure(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/none", "u", "p"));
    var account = java.util.UUID.randomUUID();
    assertThrows(IllegalStateException.class, () -> erasure.lockForErasure(account));
    assertThrows(IllegalStateException.class, () -> erasure.erase(account, java.time.Instant.EPOCH));
    assertThrows(IllegalStateException.class, () -> erasure.erased(account));
  }
}
