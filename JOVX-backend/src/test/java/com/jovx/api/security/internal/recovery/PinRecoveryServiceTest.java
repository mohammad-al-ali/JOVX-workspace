package com.jovx.api.security.internal.recovery;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.*;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import com.jovx.api.security.internal.sessions.AuthFailure;
import com.jovx.api.security.internal.sessions.AuthSettings;
import java.sql.Timestamp;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.password.PasswordEncoder;

/** Every rule of the recovery code over a recorded JDBC connection. */
class PinRecoveryServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private static final String CODE = "RC-ABCD-EFGH-JKMN";
  private static final String PHONE = "+12025550100";

  /** Transparent stand-in for bcrypt that counts comparisons. */
  static final class CountingHashes implements PasswordEncoder {
    final List<String> compared = new ArrayList<>();
    public String encode(CharSequence value) { return "{bcrypt}H(" + value + ")"; }
    public boolean matches(CharSequence value, String hash) {
      compared.add(hash);
      return encode(value).equals(hash);
    }
  }

  private final RecordedDatabase db = new RecordedDatabase();
  private final CountingHashes hashes = new CountingHashes();
  private final OwnPinVerification ownPin = mock(OwnPinVerification.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final SixDigitPinEncoder pins = mock(SixDigitPinEncoder.class);
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final Set<UUID> eligible = new HashSet<>();
  private String role = "MEMBER";
  private String status = "ACTIVE";
  private boolean known = true;
  private Object[] stored = {"{bcrypt}H(" + CODE + ")", 0, null};
  private RecoveryCodes codes;
  private PinRecoveryService service;

  @BeforeEach
  void aMemberWithACode() {
    eligible.add(member);
    db.rows = sql -> {
      if (sql.contains("FROM users a")) return known ? List.<Object[]>of(new Object[] {member.toString(), role, status}) : List.of();
      if (sql.contains("FROM identity_recovery_codes")) return stored == null ? List.of() : List.<Object[]>of(stored);
      return List.of();
    };
    when(pins.encode("135790")).thenReturn("{bcrypt}new-pin");
    LoginEligibility members = new LoginEligibility() {
      public boolean supports(String r) { return "MEMBER".equals(r); }
      public boolean allowed(UUID id, String r) { return eligible.contains(id); }
    };
    LoginIdentifier numbers = id -> "JVX-000001".equals(id) ? Optional.of(member) : Optional.empty();
    var settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
        10, Duration.ofMinutes(1), 10, Duration.ofMinutes(1));
    var clock = Clock.fixed(NOW, ZoneOffset.UTC);
    codes = new RecoveryCodes(db.source, clock, hashes);
    service = new PinRecoveryService(db.source, ownPin, actors, codes, pins, clock, settings, List.of(members), List.of(numbers));
  }

  private void refused(String identifier, String code) {
    hashes.compared.clear();
    db.log.clear();
    var failure = assertThrows(AuthFailure.class, () -> service.reset(identifier, code, "135790"));
    assertEquals(400, failure.status());
    assertEquals("INVALID_RECOVERY", failure.code());
    assertEquals(0, failure.retrySeconds());
    assertEquals(1, hashes.compared.size(), "every refusal costs exactly one comparison");
    assertEquals("commit", db.log.getLast(), "the audit is kept although the call fails");
    // A refusal never touches the account: not its PIN, sessions or PIN login lockout.
    assertTrue(db.writes("UPDATE users").isEmpty(), db.log.toString());
    assertTrue(db.writes("identity_sessions").isEmpty(), db.log.toString());
    assertTrue(db.writes("INSERT INTO identity_recovery_codes").isEmpty(), db.log.toString());
  }

  private String event() {
    var events = db.writes("identity_auth_events");
    assertEquals(1, events.size(), db.log.toString());
    return events.getFirst();
  }

  private String counter() {
    return db.writes("UPDATE identity_recovery_codes").getFirst();
  }

  @Test
  void theRightCodeResetsThePinEndsSessionsAndReplacesTheCodeInOneCommit() {
    var next = service.reset(PHONE, " rc abcd efgh jkmn ", "135790");

    assertTrue(next.recoveryCode().matches("RC-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}"));
    assertNotEquals(CODE, next.recoveryCode());
    assertTrue(db.log.get(0).startsWith("UPDATE users SET pin_hash=?,pin_changed_at=?,failed_pin_attempts=0,locked_until=NULL"));
    assertTrue(db.log.get(0).contains("{bcrypt}new-pin"));
    assertTrue(db.log.get(1).startsWith("UPDATE identity_sessions SET revoked_at"));
    assertTrue(db.log.get(2).startsWith("INSERT INTO identity_recovery_codes"));
    assertTrue(db.log.get(2).contains("ON CONFLICT (account_id) DO UPDATE"), "the used code is overwritten");
    assertTrue(db.log.get(2).contains(hashes.encode(next.recoveryCode())), "only the hash is stored");
    assertTrue(db.log.get(3).contains("PIN_RECOVERY_SUCCESS"));
    assertEquals("commit", db.log.get(4));
    assertEquals(5, db.log.size());
    // Both rows are locked, so a second use of the same code waits and then compares with the new one.
    assertTrue(db.queries.stream().allMatch(q -> q.contains("FOR UPDATE")), db.queries.toString());
  }

  @Test
  void noStatementCarriesACodeOrPinExceptAsItsHash() {
    var next = service.reset(PHONE, CODE, "135790");
    for (String line : db.log) {
      String withoutHashes = line.replace(hashes.encode(next.recoveryCode()), "").replace("{bcrypt}new-pin", "");
      for (String secret : List.of(CODE, next.recoveryCode(), "135790"))
        assertFalse(withoutHashes.contains(secret), line);
    }
    assertFalse(next.toString().contains(next.recoveryCode()));
    assertFalse(new RecoveryCodes.Stored("{bcrypt}secret", 0, null).toString().contains("secret"));
  }

  @Test
  void theMemberNumberWorksToo() {
    assertNotNull(service.reset("JVX-000001", CODE, "135790"));
    assertTrue(db.queries.getFirst().contains("a.id=?"));
  }

  @Test
  void aWrongCodeIsCountedOnTheRecoveryCounterOnly() {
    stored = new Object[] {"{bcrypt}H(" + CODE + ")", 1, null};
    refused(PHONE, "RC-ZZZZ-ZZZZ-ZZZZ");
    assertTrue(counter().contains("SET failed_attempts=?,locked_until=?"));
    assertTrue(counter().contains("[2, null, " + member), counter());
    assertTrue(event().contains("PIN_RECOVERY_FAILURE") && event().contains(member.toString()));
  }

  @Test
  void theFifthWrongCodePausesRecoveryWithTheSameAnswer() {
    stored = new Object[] {"{bcrypt}H(" + CODE + ")", 4, null};
    refused(PHONE, "RC-ZZZZ-ZZZZ-ZZZZ");
    assertTrue(counter().contains("[5, " + Timestamp.from(NOW.plus(Duration.ofMinutes(15)))), counter());
    assertTrue(event().contains("PIN_RECOVERY_LOCKED"));
  }

  @Test
  void aPausedRecoveryRefusesEvenTheRightCodeAndIsNotExtended() {
    stored = new Object[] {"{bcrypt}H(" + CODE + ")", 5, Timestamp.from(NOW.plusSeconds(1))};
    for (String code : List.of(CODE, "RC-ZZZZ-ZZZZ-ZZZZ")) {
      refused(PHONE, code);
      assertFalse(hashes.compared.getFirst().contains(CODE), "compared with the decoy, not the stored code");
      assertTrue(db.writes("UPDATE identity_recovery_codes").isEmpty());
      assertTrue(event().contains("PIN_RECOVERY_LOCKED"));
    }
  }

  @Test
  void afterThePauseTheCountStartsOverAndTheRightCodeWorks() {
    stored = new Object[] {"{bcrypt}H(" + CODE + ")", 5, Timestamp.from(NOW)};
    refused(PHONE, "RC-ZZZZ-ZZZZ-ZZZZ");
    assertTrue(counter().contains("[1, null, "), counter());
    assertNotNull(service.reset(PHONE, CODE, "135790"));
  }

  @Test
  void aMalformedCodeIsRefusedAfterTheSameWorkWithoutCounting() {
    for (String typed : List.of("123", "RC-ABCD", "not a code")) {
      refused(PHONE, typed);
      assertTrue(db.writes("UPDATE identity_recovery_codes").isEmpty());
      assertTrue(event().contains("PIN_RECOVERY_FAILURE"));
    }
  }

  @Test
  void unknownIdentifiersAnswerLikeAWrongCode() {
    known = false;
    for (String identifier : List.of("+12025550199", "JVX-999999", "someone")) {
      refused(identifier, CODE);
      assertTrue(event().contains("[") && event().contains("null, PIN_RECOVERY_FAILURE"), event());
    }
  }

  @Test
  void onlyAnActiveMemberRecoversAndNoOtherAccountsCodeIsRead() {
    for (String[] account : new String[][] {{"MEMBER", "PENDING"}, {"MEMBER", "SUSPENDED"}, {"MEMBER", "DELETED"},
        {"PARTNER", "ACTIVE"}, {"PARTNER_EMPLOYEE", "ACTIVE"}, {"ADMIN", "ACTIVE"}, {"SUPER_ADMIN", "ACTIVE"}}) {
      role = account[0];
      status = account[1];
      db.queries.clear();
      refused(PHONE, CODE);
      assertTrue(db.queries.stream().noneMatch(q -> q.contains("identity_recovery_codes")), db.queries.toString());
      assertTrue(db.writes("UPDATE identity_recovery_codes").isEmpty());
    }
  }

  @Test
  void aMemberWithoutACodeAnswersTheSame() {
    stored = null;
    refused(PHONE, CODE);
    assertTrue(db.writes("UPDATE identity_recovery_codes").isEmpty());
  }

  @Test
  void aMemberWhoMayNotSignInCannotRecoverEvenWithTheCode() {
    eligible.clear();
    refused(PHONE, CODE);
    assertTrue(db.writes("UPDATE identity_recovery_codes").isEmpty(), "the code was right, so nothing is counted");
  }

  @Test
  void theNewPinFollowsThePinPolicyBeforeAnythingIsRead() {
    for (String pin : Arrays.asList(null, "", "12345", "1234567", "abcdef", "١٢٣٤٥٦")) {
      var failure = assertThrows(AuthFailure.class, () -> service.reset(PHONE, CODE, pin));
      assertEquals("INVALID_PIN", failure.code());
    }
    assertTrue(db.queries.isEmpty() && db.log.isEmpty());
  }

  @Test
  void rotationChecksThePinThenTheSessionThenStoresANewCode() {
    var order = new ArrayList<String>();
    doAnswer(i -> order.add("pin after " + db.log.size())).when(ownPin).verifyOwnPin(member, session, "048291");
    doAnswer(i -> order.add("session after " + db.log.size())).when(actors).requireRole(member, session, "MEMBER");

    var first = service.rotate(member, session, "048291");
    assertEquals(List.of("pin after 0", "session after 0"), order);
    assertTrue(db.log.get(0).contains(hashes.encode(first.recoveryCode())));
    assertTrue(db.log.get(0).contains("failed_attempts=0,locked_until=NULL"), "a new code starts unpaused");
    assertTrue(db.log.get(1).contains("RECOVERY_CODE_ROTATED") && db.log.get(1).contains(session.toString()));
    assertEquals("commit", db.log.get(2));
    assertNotEquals(first, service.rotate(member, session, "048291"), "a retry issues another code");
  }

  @Test
  void aRefusedPinOrSessionIssuesNothing() {
    doThrow(new AuthFailure(423, "ACCOUNT_LOCKED", 60)).when(ownPin).verifyOwnPin(any(), any(), any());
    assertEquals("ACCOUNT_LOCKED", assertThrows(AuthFailure.class, () -> service.rotate(member, session, "048291")).code());
    verifyNoInteractions(actors);
    assertTrue(db.log.isEmpty());
    reset(ownPin);
    doThrow(AuthFailure.invalid()).when(actors).requireRole(any(), any(), any());
    assertThrows(AuthFailure.class, () -> service.rotate(member, session, "048291"));
    assertEquals(List.of("rollback"), db.log);
  }

  @Test
  void codeCommandsNeedTheCallersTransaction() {
    assertThrows(IllegalStateException.class, () -> codes.issue(member));
    assertThrows(IllegalStateException.class, () -> codes.revoke(member));
    assertThrows(IllegalStateException.class, () -> codes.lock(member));
    assertTrue(db.log.isEmpty());
  }

  @Test
  void theRealStoreKeepsABcryptHashAtCostTwelve() {
    var real = new RecoveryCodes(db.source, Clock.fixed(NOW, ZoneOffset.UTC));
    var issued = new org.springframework.transaction.support.TransactionTemplate(
        new org.springframework.jdbc.support.JdbcTransactionManager(db.source)).execute(s -> real.issue(member));
    String insert = db.writes("INSERT INTO identity_recovery_codes").getFirst();
    assertFalse(insert.contains(issued.recoveryCode()));
    var hash = java.util.regex.Pattern.compile("\\{bcrypt}\\$2a\\$12\\$[./A-Za-z0-9]{53}").matcher(insert);
    assertTrue(hash.find(), insert);
    var row = new RecoveryCodes.Stored(hash.group(), 0, null);
    assertTrue(real.matches(issued.recoveryCode(), row));
    assertFalse(real.matches(CODE, row));
    assertFalse(real.matches(null, row));
    assertFalse(real.matches(issued.recoveryCode(), null));
    assertTrue(db.writes("RECOVERY_CODE_ISSUED").size() == 1);
  }
}
