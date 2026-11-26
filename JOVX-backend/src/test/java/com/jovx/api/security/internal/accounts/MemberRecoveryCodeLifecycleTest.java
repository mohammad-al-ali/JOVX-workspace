package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.IssuedRecoveryCode;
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
    when(pins.encode("048291")).thenReturn("{bcrypt}pin");
    db.rows = sql -> value == null ? List.of() : List.<Object[]>of(new Object[] {value});
  }

  @Test
  void theClaimIssuesTheFirstCodeAfterActivating() {
    accountRow("{unset}00");
    when(codes.issue(member)).thenAnswer(i -> {
      assertEquals(1, db.writes("status='ACTIVE'").size());
      return new IssuedRecoveryCode("RC-ABCD-EFGH-JKMN");
    });
    assertEquals("RC-ABCD-EFGH-JKMN", tx.execute(s -> members.claim(member, "048291")).recoveryCode());
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void aRefusedClaimIssuesNothing() {
    accountRow("{bcrypt}claimed");
    assertThrows(AuthFailure.class, () -> tx.execute(s -> members.claim(member, "048291")));
    verifyNoInteractions(codes);
  }

  @Test
  void anAdministrativeResetRetiresTheCode() {
    accountRow("ACTIVE");
    tx.executeWithoutResult(s -> members.resetPin(member, "048291"));
    verify(codes).revoke(member);
    verify(codes, never()).issue(member);
  }

  @Test
  void aRefusedAdministrativeResetKeepsTheCode() {
    for (String status : Arrays.asList("PENDING", null)) {
      accountRow(status);
      assertThrows(AuthFailure.class, () -> tx.executeWithoutResult(s -> members.resetPin(member, "048291")));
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
