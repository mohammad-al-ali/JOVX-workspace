package com.jovx.api.security.internal.accounts;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.FamilyAccounts;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** What creating and closing a family account writes, without a database. */
class FamilyProvisioningTest {
  private static final Instant NOW = Instant.parse("2026-11-29T09:00:00Z");
  private final RecordedDatabase db = new RecordedDatabase();
  private final SixDigitPinEncoder pins = mock(SixDigitPinEncoder.class);
  private final FamilyProvisioning family = new FamilyProvisioning(db.source, pins);
  private final TransactionTemplate tx = new TransactionTemplate(new JdbcTransactionManager(db.source));

  @Test
  void theAccountIsActiveWithTheHashedPinAndTheFamilyRole() {
    when(pins.encode(OK_PIN)).thenReturn("{bcrypt}pin");

    UUID id = tx.execute(s -> family.create("  Sara ", "+1 202 555 0101", OK_PIN));

    var inserts = db.writes("INSERT INTO users");
    assertEquals(1, inserts.size());
    assertTrue(inserts.getFirst().contains("'ACTIVE'"));
    assertTrue(inserts.getFirst().endsWith("[" + id + ", Sara, +12025550101, {bcrypt}pin, FAMILY_MEMBER]"),
        inserts.getFirst());
    assertFalse(String.join("\n", db.log).contains(OK_PIN));
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void malformedInputWritesNothing() {
    assertThrows(IllegalArgumentException.class, () -> tx.execute(s -> family.create(" ", "+12025550101", OK_PIN)));
    assertThrows(IllegalArgumentException.class, () -> tx.execute(s -> family.create("Sara", "+12025550101", "12345")));
    assertThrows(InternationalPhone.InvalidPhoneNumber.class,
        () -> tx.execute(s -> family.create("Sara", "12345", OK_PIN)));
    assertTrue(db.writes("INSERT").isEmpty());
  }

  @Test
  void aPhoneInUseIsToldApart() {
    db.updates = sql -> { throw new DuplicateKeyException("users_phone"); };
    assertThrows(FamilyAccounts.PhoneAlreadyRegistered.class,
        () -> tx.execute(s -> family.create("Sara", "+12025550101", OK_PIN)));
    assertEquals("rollback", db.log.getLast());
  }

  @Test
  void aMissingFamilyRoleIsNotAnsweredWithAnAccount() {
    db.updates = sql -> 0;
    assertThrows(IllegalStateException.class, () -> tx.execute(s -> family.create("Sara", "+12025550101", OK_PIN)));
    assertEquals("rollback", db.log.getLast());
  }

  @Test
  void aRetryIsToldByTheStoredPhone() {
    UUID id = UUID.randomUUID();
    db.rows = sql -> java.util.List.<Object[]>of(new Object[] {"+12025550101"});
    assertTrue(family.phoneMatches(id, "+1 202 555 0101"));
    assertFalse(family.phoneMatches(id, "+12025550102"));
    assertFalse(family.phoneMatches(id, "not a phone"));
  }

  @Test
  void aResetStoresTheNewPinEndsTheLockoutAndSignsTheAccountOut() {
    UUID id = UUID.randomUUID();
    when(pins.encode(OK_PIN_2)).thenReturn("{bcrypt}new");

    tx.executeWithoutResult(s -> family.resetPin(id, OK_PIN_2, NOW));

    var stored = db.writes("UPDATE users SET pin_hash=?");
    assertEquals(1, stored.size());
    assertTrue(stored.getFirst().contains("failed_pin_attempts=0,locked_until=NULL"));
    assertTrue(stored.getFirst().contains("status='ACTIVE'"));
    assertTrue(stored.getFirst().endsWith(id + ", FAMILY_MEMBER]"), stored.getFirst());
    assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size());
    assertFalse(String.join("\n", db.log).contains(OK_PIN_2));

    db.updates = sql -> 0;
    assertThrows(IllegalStateException.class, () -> tx.executeWithoutResult(s -> family.resetPin(id, OK_PIN_2, NOW)),
        "an account of another role, or a closed one");
    assertThrows(IllegalArgumentException.class, () -> tx.executeWithoutResult(s -> family.resetPin(id, "12345", NOW)));
    assertThrows(IllegalStateException.class, () -> family.resetPin(id, OK_PIN_2, NOW), "outside a transaction");
  }

  @Test
  void closingErasesOnlyAFamilyAccount() {
    UUID id = UUID.randomUUID();
    tx.executeWithoutResult(s -> family.close(id, NOW));

    var erased = db.writes("status='DELETED'");
    assertEquals(1, erased.size());
    assertTrue(erased.getFirst().contains("phone_e164=NULL"));
    assertTrue(erased.getFirst().endsWith(id + ", FAMILY_MEMBER]"), erased.getFirst());
    assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size());
    assertEquals(1, db.writes("'ACCOUNT_DELETED'").size());

    db.updates = sql -> 0;
    assertThrows(IllegalStateException.class, () -> tx.executeWithoutResult(s -> family.close(id, NOW)),
        "an account of another role, or one already deleted");
  }

  @Test
  void bothCommandsNeedTheCallersTransaction() {
    assertThrows(IllegalStateException.class, () -> family.create("Sara", "+12025550101", OK_PIN));
    assertThrows(IllegalStateException.class, () -> family.close(UUID.randomUUID(), NOW));
    assertTrue(db.log.isEmpty());
  }

  @Test
  void theMemberErasureStillTargetsMembersOnly() {
    UUID id = UUID.randomUUID();
    var erasure = new AccountErasure(db.source);
    tx.executeWithoutResult(s -> erasure.erase(id, NOW));
    assertTrue(db.writes("status='DELETED'").getFirst().endsWith(id + ", MEMBER]"));
    assertThrows(IllegalArgumentException.class,
        () -> AccountErasure.erase(new JdbcTemplate(db.source), id, NOW, AccountRole.PARTNER));
  }
}
