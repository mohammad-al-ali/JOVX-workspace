package com.jovx.api.security.internal.sessions;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.LoginEligibility;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import java.sql.Timestamp;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.oauth2.jwt.JwtEncoder;

/**
 * The weak-PIN policy in the own-PIN change and in the PIN confirmation, over a recorded JDBC connection
 * and the real PIN encoder: what is refused, in which order, and what is never written.
 */
class WeakOwnPinChangeTest {
  private static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  private static final SixDigitPinEncoder PINS = new SixDigitPinEncoder();
  private static String current;
  private static String weakStored;

  private final UUID account = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final RecordedDatabase db = new RecordedDatabase();

  @BeforeAll
  static void hashes() {
    current = PINS.encode("048291");
    weakStored = PINS.encode("111111"); // an account created before the policy: inserted as a hash, never through it
  }

  private AuthSessionService service(String hash, int failed, Instant lockedUntil) {
    db.rows = sql -> sql.contains("FROM users a")
        ? List.<Object[]>of(new Object[] {account.toString(), "+12025550100", "MEMBER", "ACTIVE", failed,
            lockedUntil == null ? null : Timestamp.from(lockedUntil), hash})
        : sql.contains("FROM identity_sessions")
            ? List.<Object[]>of(new Object[] {session.toString(), account.toString(), TokenSupport.digest(hash),
                Timestamp.from(NOW.plusSeconds(3600)), null})
            : List.of();
    LoginEligibility everyone = new LoginEligibility() {
      public boolean supports(String r) { return true; }
      public boolean allowed(UUID id, String r) { return true; }
    };
    var settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
        10, Duration.ofMinutes(1), 10, Duration.ofMinutes(1));
    return new AuthSessionService(db.source, mock(AuthenticationManager.class), mock(JwtEncoder.class), "issuer",
        "audience", Clock.fixed(NOW, ZoneOffset.UTC), settings, List.of(everyone), List.of(), PINS);
  }

  private AuthFailure refused(AuthSessionService service, String currentPin, String newPin) {
    db.log.clear();
    return assertThrows(AuthFailure.class, () -> service.changeOwnPin(account, session, currentPin, newPin));
  }

  private void nothingStoredAndNobodySignedOut() {
    assertTrue(db.writes("pin_hash").isEmpty(), db.log.toString());
    assertTrue(db.writes("identity_sessions").isEmpty(), db.log.toString());
    assertTrue(db.writes("PIN_CHANGED").isEmpty(), db.log.toString());
    assertFalse(String.join("\n", db.log).contains("123456"), "the PIN is never written, even to the log");
  }

  @Test
  void aWeakNewPinWithTheRightCurrentOneChangesNothingAndTouchesNoCounter() {
    var failure = refused(service(current, 2, null), "048291", "123456");

    assertEquals(400, failure.status());
    assertEquals("PIN_TOO_WEAK", failure.code());
    assertEquals(0, failure.retrySeconds());
    nothingStoredAndNobodySignedOut();
    // Counters, pin_changed_at and the lockout are as they were: no write at all.
    assertTrue(db.writes("UPDATE").isEmpty(), db.log.toString());
    assertTrue(db.writes("INSERT").isEmpty(), db.log.toString());
  }

  @Test
  void aWeakNewPinWithAWrongCurrentOneStillCountsTheWrongAttemptAndAnswersTheSame() {
    var right = refused(service(current, 0, null), "048291", "123456");
    var wrong = refused(service(current, 0, null), "111111", "123456");

    assertEquals(right.status(), wrong.status());
    assertEquals(right.code(), wrong.code(), "the refusal does not tell whether the current PIN was right");
    assertEquals(right.retrySeconds(), wrong.retrySeconds());
    // The wrong attempt is counted and audited exactly as in an ordinary wrong attempt, and committed.
    assertEquals(1, db.writes("UPDATE users SET failed_pin_attempts=?").size(), db.log.toString());
    assertTrue(db.writes("UPDATE users SET failed_pin_attempts=?").getFirst().contains("[1,"), db.log.toString());
    var audit = db.writes("INSERT INTO identity_auth_events");
    assertEquals(1, audit.size(), db.log.toString());
    assertTrue(audit.getFirst().contains("PIN_CHANGE_FAILURE"), audit.getFirst());
    assertEquals("commit", db.log.getLast());
    nothingStoredAndNobodySignedOut();
  }

  @Test
  void theWeakRefusalCannotBeUsedToGuessTheCurrentPinWithoutCountingTowardsTheLockout() {
    // Four wrong attempts already: the fifth, sent with a weak new PIN, still trips the lockout.
    var failure = refused(service(current, 4, null), "111111", "123456");
    assertEquals("PIN_TOO_WEAK", failure.code(), "the answer is the same, so it says nothing about the check");
    var counted = db.writes("UPDATE users SET failed_pin_attempts=?");
    assertEquals(1, counted.size(), db.log.toString());
    assertTrue(counted.getFirst().contains("[5,") && counted.getFirst().contains("2026-12-14"), counted.getFirst());
    assertEquals("commit", db.log.getLast());

    // The next call, weak or not, meets the lockout before any PIN is compared.
    var locked = refused(service(current, 5, NOW.plusSeconds(600)), "048291", "123456");
    assertEquals(423, locked.status());
    assertEquals("ACCOUNT_LOCKED", locked.code());
    assertTrue(db.writes("UPDATE").isEmpty(), db.log.toString());
  }

  @Test
  void aNormalNewPinStillWorksAndEndsEverySession() {
    service(current, 3, null).changeOwnPin(account, session, "048291", "135790");

    var stored = db.writes("UPDATE users SET pin_hash=?");
    assertEquals(1, stored.size(), db.log.toString());
    assertTrue(stored.getFirst().contains("{bcrypt}"));
    assertTrue(stored.getFirst().contains("failed_pin_attempts=0,locked_until=NULL"));
    assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size());
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void aMalformedNewPinIsStillTheMalformedErrorAndNeverTheWeakOne() {
    var service = service(current, 0, null);
    for (String malformed : List.of("11111", "1111111", "12345a", "", " 12345"))
      assertEquals("INVALID_PIN", refused(service, "048291", malformed).code(), malformed);
    assertTrue(db.log.isEmpty(), "refused before the database is touched");
  }

  @Test
  void anAccountWhoseStoredPinIsWeakConfirmsItAndChangesItToAStrongOne() {
    // R3: the policy is for new PINs only. The old weak PIN is accepted as the current PIN ...
    service(weakStored, 0, null).verifyOwnPin(account, session, "111111");
    assertEquals(1, db.writes("UPDATE users SET failed_pin_attempts=0").size(), db.log.toString());
    assertTrue(db.writes("pin_hash").isEmpty());

    // ... and is replaced by a normal PIN without complaint.
    db.log.clear();
    service(weakStored, 0, null).changeOwnPin(account, session, "111111", "135790");
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size(), db.log.toString());

    // Choosing the same weak PIN again is refused as weak, not as a way to keep it.
    assertEquals("PIN_TOO_WEAK", refused(service(weakStored, 0, null), "111111", "111111").code());
    nothingStoredAndNobodySignedOut();
  }

  @Test
  void aWrongConfirmationOfAWeakStoredPinIsAnOrdinaryWrongPin() {
    db.log.clear();
    var service = service(weakStored, 0, null);
    var failure = assertThrows(AuthFailure.class, () -> service.verifyOwnPin(account, session, "222222"));
    assertEquals("CURRENT_PIN_INCORRECT", failure.code());
  }
}
