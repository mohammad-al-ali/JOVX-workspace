package com.jovx.api.security.internal.recovery;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.*;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
import com.jovx.api.security.internal.sessions.AuthFailure;
import com.jovx.api.security.internal.sessions.AuthSettings;
import java.time.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/** Every rule of the recovery code over a recorded JDBC connection. */
class PinRecoveryServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private static final String CODE = "RC-ABCD-EFGH-JKMN";
  private static final String WRONG = "RC-ZZZZ-ZZZZ-ZZZZ";
  private static final String STORED = "{bcrypt}H(" + CODE + ")";
  private static final String PHONE = "+12025550100";
  private static final String HOME = "198.51.100.7";
  private static final String ELSEWHERE = "203.0.113.9";

  /** Transparent stand-in for bcrypt that records comparisons and refuses to run inside a transaction. */
  final class CountingHashes implements PasswordEncoder {
    final List<String> compared = Collections.synchronizedList(new ArrayList<>());
    volatile Runnable whileComparing = () -> {};
    public String encode(CharSequence value) {
      outsideTransactions();
      return "{bcrypt}H(" + value + ")";
    }
    public boolean matches(CharSequence value, String hash) {
      outsideTransactions();
      compared.add(hash);
      whileComparing.run();
      return ("{bcrypt}H(" + value + ")").equals(hash);
    }
  }

  /** A slow hash must not run while a connection or lock is held. */
  private void outsideTransactions() {
    assertFalse(TransactionSynchronizationManager.isActualTransactionActive(), "hashing inside a transaction");
    assertFalse(TransactionSynchronizationManager.hasResource(db.source), "hashing while holding a connection");
  }

  private final RecordedDatabase db = new RecordedDatabase();
  private final CountingHashes hashes = new CountingHashes();
  private final OwnPinVerification ownPin = mock(OwnPinVerification.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final SixDigitPinEncoder pins = mock(SixDigitPinEncoder.class);
  private final AttemptLimiter attempts = mock(AttemptLimiter.class);
  /** The limiter's windows: taken places by key. */
  private final Map<String, Integer> taken = new ConcurrentHashMap<>();
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final Set<UUID> eligible = ConcurrentHashMap.newKeySet();
  private volatile String role = "MEMBER";
  private volatile String status = "ACTIVE";
  private volatile boolean known = true;
  private volatile String stored = STORED;
  private Clock clock;
  private AuthSettings settings;
  private RecoveryCodes codes;
  private PinRecoveryService service;

  @BeforeEach
  void aMemberWithACode() {
    eligible.add(member);
    db.rows = sql -> {
      if (sql.contains("FROM users a")) return known ? List.<Object[]>of(new Object[] {member.toString(), role, status}) : List.of();
      if (sql.contains("FROM identity_recovery_codes")) return known && stored != null ? List.<Object[]>of(new Object[] {stored}) : List.of();
      return List.of();
    };
    when(pins.encode(OK_PIN_2)).thenAnswer(i -> {
      outsideTransactions();
      return "{bcrypt}new-pin";
    });
    when(attempts.reserve(anyString(), anyInt(), any())).thenAnswer(i -> {
      synchronized (taken) {
        int count = taken.getOrDefault((String) i.getArgument(0), 0);
        if (count >= (int) i.getArgument(1)) return 60L;
        taken.put(i.getArgument(0), count + 1);
        return 0L;
      }
    });
    doAnswer(i -> taken.remove((String) i.getArgument(0))).when(attempts).release(anyString());
    clock = Clock.fixed(NOW, ZoneOffset.UTC);
    settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
        10, Duration.ofMinutes(1), 10, Duration.ofMinutes(1));
    codes = new RecoveryCodes(db.source, clock, hashes);
    service = service(100);
  }

  private PinRecoveryService service(int permits) {
    LoginEligibility members = new LoginEligibility() {
      public boolean supports(String r) { return "MEMBER".equals(r); }
      public boolean allowed(UUID id, String r) { return eligible.contains(id); }
    };
    LoginIdentifier numbers = id -> known && "JVX-000001".equals(id) ? Optional.of(member) : Optional.empty();
    return new PinRecoveryService(db.source, ownPin, actors, codes, pins, clock, settings, attempts,
        List.of(members), List.of(numbers), permits, Duration.ZERO);
  }

  private IssuedRecoveryCode reset(String identifier, String code, String source) {
    return service.reset(identifier, code, OK_PIN_2, source);
  }

  private void refused(String identifier, String code, String source) {
    hashes.compared.clear();
    db.log.clear();
    db.queries.clear();
    var failure = assertThrows(AuthFailure.class, () -> reset(identifier, code, source));
    assertEquals(400, failure.status());
    assertEquals("INVALID_RECOVERY", failure.code());
    assertEquals(0, failure.retrySeconds());
    assertEquals(1, hashes.compared.size(), "every refusal costs exactly one comparison");
    // A refusal never touches the account: not its PIN, sessions, code or PIN login lockout.
    assertTrue(db.writes("UPDATE users").isEmpty(), db.log.toString());
    assertTrue(db.writes("identity_sessions").isEmpty(), db.log.toString());
    assertTrue(db.writes("identity_recovery_codes").isEmpty(), db.log.toString());
  }

  private void refused(String identifier, String code) {
    refused(identifier, code, HOME);
  }

  private String event() {
    var events = db.writes("identity_auth_events");
    assertEquals(1, events.size(), db.log.toString());
    return events.getFirst();
  }

  private boolean comparedWithTheStoredCode() {
    return hashes.compared.contains(STORED);
  }

  private String sourceKey(String source) {
    return "recovery-source:" + member + "|" + source;
  }

  private String accountKey() {
    return "recovery-account:" + member;
  }

  @Test
  void theRightCodeResetsThePinEndsSessionsAndStaysValidInOneCommit() {
    var answer = reset(PHONE, " rc abcd efgh jkmn ", HOME);

    assertEquals(CODE, answer.recoveryCode(), "the same code in canonical form, for older app versions");
    assertTrue(db.writes("identity_recovery_codes").isEmpty(), "the code is not used up");
    assertTrue(db.log.get(0).startsWith("UPDATE users SET pin_hash=?,pin_changed_at=?,failed_pin_attempts=0,locked_until=NULL"));
    assertTrue(db.log.get(0).contains("{bcrypt}new-pin"));
    assertTrue(db.log.get(1).startsWith("UPDATE identity_sessions SET revoked_at"));
    assertTrue(db.log.get(2).contains("PIN_RECOVERY_SUCCESS"));
    assertEquals("commit", db.log.get(3));
    assertEquals(4, db.log.size());
    // Only the account row is locked, and only after hashing.
    assertEquals(1, db.queries.stream().filter(q -> q.contains("FOR UPDATE")).count(), db.queries.toString());
    assertEquals(1, db.queries.stream().filter(q -> q.contains("FOR UPDATE OF a")).count());
    assertTrue(taken.isEmpty(), "success clears both counts");
    assertEquals(CODE, reset(PHONE, CODE, HOME).recoveryCode(), "and works again");
  }

  @Test
  void noStatementCarriesACodeOrPinExceptAsItsHash() {
    var next = reset(PHONE, CODE, HOME);
    for (String line : db.log) {
      String withoutHashes = line.replace(STORED, "")
          .replace("{bcrypt}new-pin", "");
      for (String secret : List.of(CODE, next.recoveryCode(), OK_PIN_2))
        assertFalse(withoutHashes.contains(secret), line);
    }
    assertFalse(next.toString().contains(next.recoveryCode()));
    assertFalse(new RecoveryCodes.Prepared("secret-code", "secret-hash").toString().contains("secret"));
  }

  /** Nothing was looked up, reserved, compared, hashed, written or audited: the refusal came first. */
  private void nothingHappened() {
    assertTrue(db.queries.isEmpty(), "nothing is read: " + db.queries);
    assertTrue(db.log.isEmpty(), "nothing is written or audited: " + db.log);
    assertTrue(hashes.compared.isEmpty(), "no code is compared");
    assertTrue(taken.isEmpty(), "no attempt is reserved");
    verifyNoInteractions(attempts);
    verify(pins, never()).encode(anyString());
  }

  private void weakIsRefusedFirst(PinRecoveryService service, String identifier, String code, String source) {
    db.log.clear();
    db.queries.clear();
    var failure = assertThrows(WeakPinException.class, () -> service.reset(identifier, code, weakPin(), source));
    assertEquals("PIN_TOO_WEAK", failure.getMessage());
    nothingHappened();
  }

  @Test
  void aWeakNewPinIsRefusedFirstWhetherTheCodeIsRightWrongOrUnknown() {
    weakIsRefusedFirst(service, PHONE, CODE, HOME);
    weakIsRefusedFirst(service, PHONE, WRONG, HOME);
    weakIsRefusedFirst(service, "+12025550199", CODE, HOME);
    weakIsRefusedFirst(service, PHONE, "not a code", HOME);
  }

  @Test
  void aWeakNewPinNeedsNoPermitSoItIsNotAnsweredBusyAndCostsNothingWhenPaused() {
    // No permit at all: with none available a normal PIN is told to wait, a weak one is still refused as weak.
    var saturated = service(0);
    var busy = assertThrows(AuthFailure.class, () -> saturated.reset(PHONE, CODE, OK_PIN_2, HOME));
    assertEquals("RECOVERY_BUSY", busy.code());
    weakIsRefusedFirst(saturated, PHONE, CODE, HOME);

    // A paused address and a spent account ceiling change nothing either.
    for (int i = 0; i < 5; i++) refused(PHONE, WRONG, ELSEWHERE);
    var before = Map.copyOf(taken);
    hashes.compared.clear();
    db.log.clear();
    db.queries.clear();
    var failure = assertThrows(WeakPinException.class, () -> service.reset(PHONE, CODE, weakPin(), ELSEWHERE));
    assertEquals("PIN_TOO_WEAK", failure.getMessage());
    assertEquals(before, Map.copyOf(taken), "no attempt is taken");
    assertTrue(db.log.isEmpty() && db.queries.isEmpty() && hashes.compared.isEmpty());
  }

  @Test
  void aWeakAttemptLeavesTheGuessBudgetExactlyAsItWas() {
    for (int i = 0; i < 20; i++) weakIsRefusedFirst(service, PHONE, CODE, HOME);
    assertNotNull(reset(PHONE, CODE, HOME), "the owner's recovery is not affected");
  }

  @Test
  void aNormalNewPinStillResetsAfterAWeakOneWasRefused() {
    weakIsRefusedFirst(service, PHONE, CODE, HOME);
    assertEquals(CODE, reset(PHONE, CODE, HOME).recoveryCode());
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size());
    assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size());
  }

  @Test
  void aMalformedNewPinIsStillTheMalformedErrorAndCostsNoAttempt() {
    String weak = weakPin();
    for (String malformed : List.of(weak.substring(1), weak + "0", weak.substring(1) + "a", "")) {
      var failure = assertThrows(AuthFailure.class, () -> service.reset(PHONE, CODE, malformed, HOME));
      assertEquals("INVALID_PIN", failure.code(), malformed);
    }
    nothingHappened();
  }

  @Test
  void theMemberNumberSharesThePhonesCounts() {
    refused("JVX-000001", WRONG);
    refused(PHONE, WRONG);
    assertEquals(Map.of(sourceKey(HOME), 2, accountKey(), 2), taken);
    assertNotNull(reset("JVX-000001", CODE, HOME));
  }

  @Test
  void aWrongCodeTakesAnAttemptAndIsAudited() {
    refused(PHONE, WRONG);
    verify(attempts).reserve(sourceKey(HOME), 5, Duration.ofMinutes(15));
    verify(attempts).reserve(accountKey(), 200, Duration.ofHours(1));
    verify(attempts, never()).release(anyString());
    assertTrue(event().contains("PIN_RECOVERY_FAILURE") && event().contains(member.toString()));
  }

  @Test
  void theAttemptIsTakenBeforeTheComparison() {
    hashes.whileComparing = () -> assertEquals(Map.of(sourceKey(HOME), 1, accountKey(), 1), taken);
    refused(PHONE, WRONG);
  }

  @Test
  void fiveWrongCodesPauseThatAddressOnly() {
    for (int i = 0; i < 5; i++) refused(PHONE, WRONG, ELSEWHERE);

    refused(PHONE, CODE, ELSEWHERE);
    assertFalse(comparedWithTheStoredCode(), "compared with the decoy, not the stored code");
    assertTrue(event().contains("PIN_RECOVERY_LOCKED"));
    assertEquals(5, taken.get(accountKey()), "a paused address takes nothing from the account's ceiling");
    assertNotNull(reset(PHONE, CODE, HOME), "the owner elsewhere is not affected");
  }

  @Test
  void theAccountCeilingBoundsManyAddressesTogether() {
    for (int i = 0; i < PinRecoveryService.ACCOUNT_CEILING; i++) refused(PHONE, WRONG, "10.0." + (i / 5) + ".1");

    refused(PHONE, CODE, HOME);
    assertFalse(comparedWithTheStoredCode());
    assertTrue(event().contains("PIN_RECOVERY_LOCKED"));
  }

  @Test
  void parallelGuessesCannotOutrunTheCount() throws Exception {
    var guesses = parallel(20, () -> reset(PHONE, WRONG, HOME));
    assertEquals(20, guesses.stream().filter("INVALID_RECOVERY"::equals).count(), guesses.toString());
    assertEquals(5, hashes.compared.stream().filter(STORED::equals).count(), "no more than five guesses reach the code");
    assertEquals(15, hashes.compared.stream().filter(h -> !STORED.equals(h)).count());
  }

  @Test
  void twoRequestsThatBothMatchedBothResetBecauseTheCodeIsNotUsedUp() throws Exception {
    var bothCompared = new CyclicBarrier(2);
    hashes.whileComparing = () -> {
      try { bothCompared.await(10, TimeUnit.SECONDS); } catch (Exception e) { throw new IllegalStateException(e); }
    };

    var results = parallel(2, () -> reset(PHONE, CODE, HOME));

    assertEquals(List.of("OK", "OK"), results);
    assertEquals(2, db.writes("UPDATE users SET pin_hash").size());
    assertEquals(2, db.writes("PIN_RECOVERY_SUCCESS").size());
    assertTrue(db.writes("identity_recovery_codes").isEmpty());
  }

  @Test
  void aCodeThatWasRetiredWhileHashingResetsNothing() {
    // An administrative reset or a rotation committed between the comparison and the write.
    hashes.whileComparing = () -> stored = "{bcrypt}H(RC-WXYZ-2345-6789)";
    refused(PHONE, CODE);
    assertTrue(event().contains("PIN_RECOVERY_FAILURE"));
    hashes.whileComparing = () -> stored = null;
    stored = STORED;
    refused(PHONE, CODE);
  }

  @Test
  void anAccountThatChangedWhileHashingIsLeftAlone() {
    hashes.whileComparing = () -> status = "SUSPENDED";
    refused(PHONE, CODE);
    assertTrue(event().contains("PIN_RECOVERY_FAILURE"));
  }

  @Test
  void onlyAFewRequestsHashAtOnceAndTheRestAreToldToRetry() throws Exception {
    service = service(1);
    var started = new CountDownLatch(1);
    var finish = new CountDownLatch(1);
    hashes.whileComparing = () -> {
      started.countDown();
      try { assertTrue(finish.await(10, TimeUnit.SECONDS)); } catch (InterruptedException e) { throw new IllegalStateException(e); }
    };
    var pool = Executors.newSingleThreadExecutor();
    try {
      var first = pool.submit(() -> outcome(() -> reset(PHONE, WRONG, HOME)));
      assertTrue(started.await(10, TimeUnit.SECONDS));
      int queries = db.queries.size();
      var counted = Map.copyOf(taken);
      for (String identifier : List.of(PHONE, "+12025550199", "JVX-999999")) {
        var busy = assertThrows(AuthFailure.class, () -> reset(identifier, CODE, ELSEWHERE));
        assertEquals(503, busy.status());
        assertEquals("RECOVERY_BUSY", busy.code());
        assertEquals(2, busy.retrySeconds());
      }
      assertEquals(queries, db.queries.size(), "a busy answer reads nothing");
      assertEquals(counted, taken, "and costs no attempt");
      finish.countDown();
      assertEquals("INVALID_RECOVERY", first.get(10, TimeUnit.SECONDS));
    } finally {
      pool.shutdownNow();
    }
    assertNotNull(reset(PHONE, CODE, HOME), "the permit is returned after a refusal");
    assertNotNull(reset(PHONE, CODE, HOME), "and after a success");
  }

  @Test
  void aMalformedCodeIsRefusedAfterTheSameWorkWithoutTakingAnAttempt() {
    for (String typed : List.of("123", "RC-ABCD", "not a code")) {
      refused(PHONE, typed);
      assertTrue(event().contains("PIN_RECOVERY_FAILURE"));
    }
    verifyNoInteractions(attempts);
  }

  /** The statements, in order, without their parameters. */
  private List<String> shape() {
    return java.util.stream.Stream.concat(db.queries.stream(), db.log.stream())
        .map(l -> l.replaceAll(" \\[.*", "")).toList();
  }

  @Test
  void unknownIdentifiersDoTheSameWorkAndAreLimitedTheSame() {
    refused(PHONE, WRONG);
    var byPhone = shape();
    refused("JVX-000001", WRONG);
    var byNumber = shape();
    known = false;
    for (String identifier : List.of("+12025550199", "JVX-999999", "someone")) {
      taken.clear();
      refused(identifier, WRONG);
      assertEquals(identifier.startsWith("+") ? byPhone : byNumber, shape(), identifier);
      assertEquals(2, taken.size(), "counted like an account");
      assertTrue(event().contains("null, PIN_RECOVERY_FAILURE"), event());
      for (int i = 0; i < 4; i++) refused(identifier, WRONG);
      refused(identifier, WRONG);
      assertTrue(event().contains("PIN_RECOVERY_LOCKED"), event());
    }
  }

  @Test
  void onlyAnActiveMemberRecoversAndNoOtherAccountsCodeIsRead() {
    for (String[] account : new String[][] {{"MEMBER", "PENDING"}, {"MEMBER", "SUSPENDED"}, {"MEMBER", "DELETED"},
        {"PARTNER", "ACTIVE"}, {"PARTNER_EMPLOYEE", "ACTIVE"}, {"ADMIN", "ACTIVE"}, {"SUPER_ADMIN", "ACTIVE"}}) {
      role = account[0];
      status = account[1];
      taken.clear();
      refused(PHONE, CODE);
      assertFalse(comparedWithTheStoredCode());
      assertTrue(db.queries.stream().filter(q -> q.contains("identity_recovery_codes"))
          .noneMatch(q -> q.contains(member.toString())), db.queries.toString());
    }
  }

  @Test
  void aMemberWithoutACodeAnswersTheSame() {
    stored = null;
    refused(PHONE, CODE);
  }

  @Test
  void aMemberWhoMayNotSignInCannotRecoverEvenWithTheCode() {
    eligible.clear();
    refused(PHONE, CODE);
  }

  @Test
  void theNewPinFollowsThePinPolicyBeforeAnythingIsRead() {
    for (String pin : Arrays.asList(null, "", "12345", "1234567", "abcdef", "١٢٣٤٥٦")) {
      var failure = assertThrows(AuthFailure.class, () -> service.reset(PHONE, CODE, pin, HOME));
      assertEquals("INVALID_PIN", failure.code());
    }
    assertTrue(db.queries.isEmpty() && db.log.isEmpty());
    verifyNoInteractions(attempts);
  }

  @Test
  void rotationChecksThePinThenTheSessionThenStoresANewCode() {
    var order = new ArrayList<String>();
    doAnswer(i -> order.add("pin after " + db.log.size())).when(ownPin).verifyOwnPin(member, session, OK_PIN);
    doAnswer(i -> order.add("session after " + db.log.size())).when(actors).requireRole(member, session, "MEMBER");

    var first = service.rotate(member, session, OK_PIN);
    assertEquals(List.of("pin after 0", "session after 0"), order);
    assertTrue(db.log.get(0).startsWith("INSERT INTO identity_recovery_codes"));
    assertTrue(db.log.get(0).contains("ON CONFLICT (account_id) DO UPDATE"));
    assertTrue(db.log.get(0).contains("{bcrypt}H(" + first.recoveryCode() + ")"));
    assertTrue(db.log.get(1).contains("RECOVERY_CODE_ROTATED") && db.log.get(1).contains(session.toString()));
    assertEquals("commit", db.log.get(2));
    assertNotEquals(first, service.rotate(member, session, OK_PIN), "a retry issues another code");
  }

  @Test
  void aMemberRotatesOnlyAFewTimesAnHour() {
    for (int i = 0; i < 5; i++) service.rotate(member, session, OK_PIN);
    db.log.clear();
    clearInvocations(ownPin);

    var limited = assertThrows(AuthFailure.class, () -> service.rotate(member, session, OK_PIN));

    assertEquals(429, limited.status());
    assertEquals("RATE_LIMITED", limited.code());
    assertEquals(60, limited.retrySeconds());
    verify(attempts, times(6)).reserve("recovery-rotation:" + member, 5, Duration.ofHours(1));
    verifyNoInteractions(ownPin);
    assertTrue(db.log.isEmpty());
    assertNotNull(service.rotate(UUID.randomUUID(), session, OK_PIN), "another member has their own count");
  }

  @Test
  void aRefusedPinOrSessionIssuesNothing() {
    doThrow(new AuthFailure(423, "ACCOUNT_LOCKED", 60)).when(ownPin).verifyOwnPin(any(), any(), any());
    assertEquals("ACCOUNT_LOCKED", assertThrows(AuthFailure.class, () -> service.rotate(member, session, OK_PIN)).code());
    verifyNoInteractions(actors);
    assertTrue(db.log.isEmpty());
    org.mockito.Mockito.reset(ownPin);
    doThrow(AuthFailure.invalid()).when(actors).requireRole(any(), any(), any());
    assertThrows(AuthFailure.class, () -> service.rotate(member, session, OK_PIN));
    assertEquals(List.of("rollback"), db.log);
  }

  @Test
  void codeWritesNeedTheCallersTransaction() {
    var prepared = codes.prepare();
    assertThrows(IllegalStateException.class, () -> codes.issue(member));
    assertThrows(IllegalStateException.class, () -> codes.replace(member, prepared, RecoveryCodes.ROTATED, null));
    assertThrows(IllegalStateException.class, () -> codes.stillStored(member, STORED));
    assertThrows(IllegalStateException.class, () -> codes.revoke(member));
    assertTrue(db.log.isEmpty());
  }

  @Test
  void theRealStoreKeepsABcryptHashAtCostTwelve() {
    var real = new RecoveryCodes(db.source, clock);
    var issued = new org.springframework.transaction.support.TransactionTemplate(
        new org.springframework.jdbc.support.JdbcTransactionManager(db.source)).execute(s -> real.issue(member));
    String insert = db.writes("INSERT INTO identity_recovery_codes").getFirst();
    assertFalse(insert.contains(issued.recoveryCode()));
    var hash = java.util.regex.Pattern.compile("\\{bcrypt}\\$2a\\$12\\$[./A-Za-z0-9]{53}").matcher(insert);
    assertTrue(hash.find(), insert);
    assertTrue(real.matches(issued.recoveryCode(), hash.group()));
    assertFalse(real.matches(CODE, hash.group()));
    assertFalse(real.matches(null, hash.group()));
    assertFalse(real.matches(issued.recoveryCode(), null));
    assertEquals(1, db.writes("RECOVERY_CODE_ISSUED").size());
  }

  @Test
  void aPrintedCodeIsStoredAsTheHashOfItsCanonicalFormAndComparedAsTyped() {
    var real = new RecoveryCodes(db.source, clock);
    for (String typed : Arrays.asList(null, "", "12345", "RC-ABCD-EFGH", "RC-ABCD-EFGH-JKMN-PQRS"))
      assertTrue(real.hashTyped(typed).isEmpty(), String.valueOf(typed));
    String hash = real.hashTyped(" rc abcd efgh jkmn ").orElseThrow();
    assertTrue(hash.matches("\\{bcrypt}\\$2a\\$12\\$[./A-Za-z0-9]{53}"), hash);
    assertTrue(db.log.isEmpty() && db.queries.isEmpty(), "hashing touches no database");
    assertThrows(IllegalStateException.class, () -> real.register(member, hash));

    new org.springframework.transaction.support.TransactionTemplate(
        new org.springframework.jdbc.support.JdbcTransactionManager(db.source))
        .executeWithoutResult(s -> real.register(member, hash));
    String insert = db.writes("INSERT INTO identity_recovery_codes").getFirst();
    assertTrue(insert.contains(hash) && !insert.contains("ABCD") && !insert.contains("ON CONFLICT"), insert);
    assertEquals(1, db.writes("RECOVERY_CODE_REGISTERED").size());

    db.rows = sql -> List.<Object[]>of(new Object[] {hash});
    assertTrue(real.present(member));
    assertTrue(real.matchesTyped(member, "ABCDEFGHJKMN"));
    assertFalse(real.matchesTyped(member, "RC-WXYZ-2345-6789"));
    assertFalse(real.matchesTyped(member, "not a code"));
    db.rows = sql -> List.of();
    assertFalse(real.present(member));
    assertFalse(real.matchesTyped(member, "RC-ABCD-EFGH-JKMN"));
  }

  private static String outcome(Runnable call) {
    try {
      call.run();
      return "OK";
    } catch (AuthFailure failure) {
      return failure.code();
    }
  }

  private static List<String> parallel(int count, Runnable call) throws Exception {
    var pool = Executors.newFixedThreadPool(count);
    try {
      var start = new CountDownLatch(1);
      var futures = new ArrayList<Future<String>>();
      for (int i = 0; i < count; i++) futures.add(pool.submit(() -> {
        start.await();
        return outcome(call);
      }));
      start.countDown();
      var results = new ArrayList<String>();
      for (var future : futures) results.add(future.get(20, TimeUnit.SECONDS));
      return results;
    } finally {
      pool.shutdownNow();
    }
  }
}
