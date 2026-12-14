package com.jovx.api.security.internal.accounts;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.IssuedRecoveryCode;
import com.jovx.api.security.api.MemberAccounts;
import com.jovx.api.security.internal.recovery.RecoveryCodes;
import com.jovx.api.security.internal.sessions.AuthFailure;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** When account commands issue, retire and erase the recovery code. */
class MemberRecoveryCodeLifecycleTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private final RecordedDatabase db = new RecordedDatabase();
  private final RecoveryCodes codes = mock(RecoveryCodes.class);
  private final SixDigitPinEncoder pins = mock(SixDigitPinEncoder.class);
  private final MemberProvisioning members =
      new MemberProvisioning(db.source, pins, Clock.fixed(NOW, ZoneOffset.UTC), codes);
  private final TransactionTemplate tx = new TransactionTemplate(new JdbcTransactionManager(db.source));
  private final UUID member = UUID.randomUUID();

  private void accountRow(String value) {
    when(pins.encode(OK_PIN)).thenReturn("{bcrypt}pin");
    db.rows = sql -> value == null ? List.of() : List.<Object[]>of(new Object[] {value});
  }

  @Test
  void theSaleStoresThePrintedCodeWithTheNewAccount() {
    when(codes.hashTyped("rc abcd efgh jkmn")).thenReturn(Optional.of("{bcrypt}printed"));
    var printed = members.printedRecoveryCode("rc abcd efgh jkmn");
    assertTrue(db.log.isEmpty(), "hashed before any statement");
    assertFalse(printed.toString().contains("printed"));
    UUID created = tx.execute(s -> {
      UUID id = members.createUnclaimed("Member", "+12025550100", printed);
      assertEquals(1, db.writes("'PENDING'").size());
      verify(codes).register(id, "{bcrypt}printed");
      return id;
    });
    assertNotNull(created);
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void whatCannotBeACodeIsRefusedBeforeTheSale() {
    when(codes.hashTyped("12345")).thenReturn(Optional.empty());
    assertThrows(MemberAccounts.InvalidRecoveryCode.class, () -> members.printedRecoveryCode("12345"));
    assertTrue(db.log.isEmpty());
  }

  @Test
  void theClaimKeepsThePrintedCode() {
    accountRow("{unset}00");
    when(codes.present(member)).thenReturn(true);
    assertTrue(tx.execute(s -> members.claim(member, OK_PIN)).isEmpty());
    assertEquals(1, db.writes("status='ACTIVE'").size());
    verify(codes, never()).issue(member);
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void theClaimOfAnAccountSoldWithoutACodeIssuesItsFirst() {
    accountRow("{unset}00");
    when(codes.issue(member)).thenAnswer(i -> {
      assertEquals(1, db.writes("status='ACTIVE'").size());
      return new IssuedRecoveryCode("RC-ABCD-EFGH-JKMN");
    });
    assertEquals("RC-ABCD-EFGH-JKMN", tx.execute(s -> members.claim(member, OK_PIN)).orElseThrow().recoveryCode());
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void aRetriedSaleIsComparedWithTheStoredCode() {
    when(codes.matchesTyped(member, "RC-ABCD-EFGH-JKMN")).thenReturn(true);
    assertTrue(members.recoveryCodeMatches(member, "RC-ABCD-EFGH-JKMN"));
    assertFalse(members.recoveryCodeMatches(member, "RC-WXYZ-2345-6789"));
  }

  @Test
  void aRefusedClaimIssuesNothing() {
    accountRow("{bcrypt}claimed");
    assertThrows(AuthFailure.class, () -> tx.execute(s -> members.claim(member, OK_PIN)));
    verifyNoInteractions(codes);
  }

  @Test
  void anAdministrativeResetRetiresTheCode() {
    accountRow("ACTIVE");
    tx.executeWithoutResult(s -> members.resetPin(member, OK_PIN));
    verify(codes).revoke(member);
    verify(codes, never()).issue(member);
  }

  @Test
  void aRefusedAdministrativeResetKeepsTheCode() {
    for (String status : Arrays.asList("PENDING", null)) {
      accountRow(status);
      assertThrows(AuthFailure.class, () -> tx.executeWithoutResult(s -> members.resetPin(member, OK_PIN)));
    }
    verifyNoInteractions(codes);
  }

  @Test
  void accountDeletionErasesTheCode() {
    var erasure = new AccountErasure(db.source);
    tx.executeWithoutResult(s -> erasure.erase(member, NOW));
    assertEquals(List.of("DELETE FROM identity_recovery_codes WHERE account_id=? [" + member + "]"),
        db.writes("identity_recovery_codes"));
    assertEquals("commit", db.log.getLast());
  }
}
