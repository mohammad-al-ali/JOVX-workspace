package com.jovx.api.security.internal.sessions;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.LoginEligibility;
import com.jovx.api.security.api.WeakPinException;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import java.sql.Timestamp;
import java.time.*;
import java.util.*;
import java.util.concurrent.atomic.AtomicInteger;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;

/**
 * The weak-PIN policy in the own-PIN change and in the PIN confirmation, over a recorded JDBC connection
 * and the real PIN encoder. A weak new PIN is input validation like a malformed one: answered first, before
 * anything is read, compared, counted or audited. No test spells out a refused PIN.
 */
class WeakOwnPinChangeTest {
  private static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  private static final SixDigitPinEncoder PINS = new SixDigitPinEncoder();
  private static String current;
  private static String weakStored;

  private final UUID account = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final RecordedDatabase db = new RecordedDatabase();
  private final AtomicInteger comparisons = new AtomicInteger();
  private final AtomicInteger hashings = new AtomicInteger();

  @BeforeAll
  static void hashes() {
    current = PINS.encode(OK_PIN);
    weakStored = PINS.encode(weakPin()); // an account created before the policy: inserted as a hash, never through it
  }

  /** The real encoder, counting what the service asks of it. */
  private final PasswordEncoder counting = new PasswordEncoder() {
    public String encode(CharSequence raw) { hashings.incrementAndGet(); return PINS.encode(raw); }
    public boolean matches(CharSequence raw, String hash) { comparisons.incrementAndGet(); return PINS.matches(raw, hash); }
  };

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
        "audience", Clock.fixed(NOW, ZoneOffset.UTC), settings, List.of(everyone), List.of(), counting, List.of());
  }

  /** The refusal came first: no query, no write (counter, audit, hash, session), no commit, no PIN comparison. */
  private void nothingReadOrWritten() {
    assertTrue(db.queries.isEmpty(), "nothing is read: " + db.queries);
    assertTrue(db.log.isEmpty(), "nothing is written, not even a transaction: " + db.log);
    assertEquals(0, comparisons.get(), "no PIN is compared");
    assertEquals(0, hashings.get(), "nothing is hashed");
  }

  @Test
  void aWeakNewPinIsRefusedFirstWhetherTheCurrentPinIsRightOrWrong() {
    var right = assertThrows(WeakPinException.class,
        () -> service(current, 2, null).changeOwnPin(account, session, OK_PIN, weakPin()));
    nothingReadOrWritten();
    var wrong = assertThrows(WeakPinException.class,
        () -> service(current, 2, null).changeOwnPin(account, session, OK_PIN_5, weakPin()));
    nothingReadOrWritten();

    assertEquals("PIN_TOO_WEAK", right.getMessage());
    assertEquals(right.getMessage(), wrong.getMessage(), "the answer depends only on what was typed");
    assertFalse(right.getMessage().contains(weakPin()));
  }

  @Test
  void aLockedAccountTypingAWeakNewPinGetsTheWeakAnswerLikeAMalformedOneGetsTheMalformedAnswer() {
    var locked = service(current, 5, NOW.plusSeconds(600));
    // What INVALID_PIN does today: answered before the lockout is looked at. The weak answer mirrors it exactly.
    String malformed = weakPin().substring(1);
    var invalid = assertThrows(AuthFailure.class, () -> locked.changeOwnPin(account, session, OK_PIN, malformed));
    assertEquals("INVALID_PIN", invalid.code());
    nothingReadOrWritten();
    assertThrows(WeakPinException.class, () -> locked.changeOwnPin(account, session, OK_PIN, weakPin()));
    nothingReadOrWritten();

    // An acceptable new PIN meets the lockout as before.
    var refused = assertThrows(AuthFailure.class, () -> locked.changeOwnPin(account, session, OK_PIN, OK_PIN_2));
    assertEquals(423, refused.status());
    assertEquals("ACCOUNT_LOCKED", refused.code());
    assertTrue(db.writes("UPDATE").isEmpty(), db.log.toString());
  }

  @Test
  void aWeakNewPinCostsNoAttemptEvenOnTheAttemptThatWouldHaveLockedTheAccount() {
    for (int i = 0; i < 10; i++)
      assertThrows(WeakPinException.class, () -> service(current, 4, null).changeOwnPin(account, session, OK_PIN_5, weakPin()));
    nothingReadOrWritten();
  }

  @Test
  void aWrongCurrentPinWithAnAcceptableNewPinIsStillCountedAndAudited() {
    var failure = assertThrows(AuthFailure.class,
        () -> service(current, 0, null).changeOwnPin(account, session, OK_PIN_5, OK_PIN_2));
    assertEquals("CURRENT_PIN_INCORRECT", failure.code());
    assertEquals(1, db.writes("UPDATE users SET failed_pin_attempts=?").size(), db.log.toString());
    assertEquals(1, db.writes("INSERT INTO identity_auth_events").size());
    assertTrue(db.writes("pin_hash").isEmpty());
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void aNormalNewPinStillWorksAndEndsEverySession() {
    service(current, 3, null).changeOwnPin(account, session, OK_PIN, OK_PIN_2);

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
    String weak = weakPin();
    for (String malformed : List.of(weak.substring(1), weak + "0", weak.substring(1) + "a", "", " " + weak.substring(1)))
      assertEquals("INVALID_PIN",
          assertThrows(AuthFailure.class, () -> service.changeOwnPin(account, session, OK_PIN, malformed)).code(), malformed);
    nothingReadOrWritten();
  }

  @Test
  void anAccountWhoseStoredPinIsWeakConfirmsItAndChangesItToAnAcceptableOne() {
    // R3: the policy is for new PINs only. The old weak PIN is accepted as the current PIN ...
    service(weakStored, 0, null).verifyOwnPin(account, session, weakPin());
    assertEquals(1, db.writes("UPDATE users SET failed_pin_attempts=0").size(), db.log.toString());
    assertTrue(db.writes("pin_hash").isEmpty());

    // ... and is replaced by an acceptable PIN without complaint.
    db.log.clear();
    service(weakStored, 0, null).changeOwnPin(account, session, weakPin(), OK_PIN_2);
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size(), db.log.toString());

    // Choosing the same weak PIN again is refused as weak, not as a way to keep it.
    db.log.clear();
    db.queries.clear();
    assertThrows(WeakPinException.class, () -> service(weakStored, 0, null).changeOwnPin(account, session, weakPin(), weakPin()));
    assertTrue(db.log.isEmpty());
  }

  @Test
  void aWrongConfirmationOfAWeakStoredPinIsAnOrdinaryWrongPin() {
    var service = service(weakStored, 0, null);
    var failure = assertThrows(AuthFailure.class, () -> service.verifyOwnPin(account, session, OK_PIN_5));
    assertEquals("CURRENT_PIN_INCORRECT", failure.code());
  }
}
