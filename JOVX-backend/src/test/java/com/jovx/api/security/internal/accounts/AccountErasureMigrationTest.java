package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** What V21 requires of a deleted account must be what the code writes. */
class AccountErasureMigrationTest {
  @Test
  void theMigrationRequiresTheNameAndCredentialMarkerTheCodeWrites() throws Exception {
    String sql;
    try (var in = getClass().getResourceAsStream("/db/postgresql/V21__account_deletion.sql")) {
      sql = new String(in.readAllBytes(), StandardCharsets.UTF_8);
    }
    assertTrue(sql.contains("\"name\" = '" + AccountErasure.DELETED_NAME + "'"));
    assertTrue(sql.contains("\"pin_hash\" LIKE '" + AccountErasure.DELETED_PREFIX + "%'"));
    assertFalse(new SixDigitPinEncoder().matches("048291", AccountErasure.DELETED_PREFIX + "00"));
  }

  /** V27 replaces the V21 constraint so that a family account can be erased the same way. */
  @Test
  void theFamilyMigrationKeepsThoseRequirementsForMembersAndFamilyAccounts() throws Exception {
    String sql;
    try (var in = getClass().getResourceAsStream("/db/postgresql/V27__family_accounts.sql")) {
      sql = new String(in.readAllBytes(), StandardCharsets.UTF_8);
    }
    assertTrue(sql.contains("\"name\" = '" + AccountErasure.DELETED_NAME + "'"));
    assertTrue(sql.contains("\"pin_hash\" LIKE '" + AccountErasure.DELETED_PREFIX + "%'"));
    assertTrue(sql.contains("\"role_id\" IN (4,7)"));
    assertTrue(sql.contains("(7,'" + AccountRole.FAMILY_MEMBER.name() + "',"));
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
