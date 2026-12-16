package com.jovx.api.security.internal.sessions;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.LoginEligibility;
import java.sql.Timestamp;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * Sign-in by the printed card, over a recorded JDBC connection. The card path is the phone path with the
 * account already found, so these tests also compare what both write: the same statements in the same order,
 * the same counter and the same failures. Only the audit action differs (a _CARD suffix).
 */
class CardSignInTest {
  private static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  private static final String PHONE = "+12025550100";
  private static final String HASH = "{bcrypt}stored";
  private static final String RIGHT = "048291";

  private final UUID account = UUID.randomUUID();
  private final RecordedDatabase db = new RecordedDatabase();
  private final AuthenticationManager authentication = mock(AuthenticationManager.class);
  private final PasswordEncoder pins = mock(PasswordEncoder.class);
  private String role = "MEMBER";
  private String status = "ACTIVE";
  private int failed;
  private Instant lockedUntil;
  private boolean eligible = true;
  /** Roles that have a LoginEligibility policy, like FAMILY_MEMBER and PARTNER have in production. */
  private Set<String> supported = Set.of("MEMBER");
  private final List<UUID> signIns = new java.util.ArrayList<>();
  private AuthSessionService service;

  @BeforeEach
  void aMemberWithAPin() {
    db.rows = sql -> sql.contains("FROM users a")
        ? List.<Object[]>of(new Object[] {account.toString(), PHONE, role, status, failed,
            lockedUntil == null ? null : Timestamp.from(lockedUntil), HASH})
        : List.of();
    // The PIN check of both paths: the account's phone and the typed PIN go through the same manager.
    when(authentication.authenticate(any())).thenAnswer(i -> {
      var token = (UsernamePasswordAuthenticationToken) i.getArgument(0);
      if (!PHONE.equals(token.getName()) || !RIGHT.equals(token.getCredentials())) throw new BadCredentialsException("no");
      return token;
    });
    var jwt = new Jwt("access-token", NOW, NOW.plusSeconds(3600), Map.of("alg", "RS256"), Map.of("sub", account.toString()));
    var signer = mock(JwtEncoder.class);
    when(signer.encode(any())).thenReturn(jwt);
    LoginEligibility policy = new LoginEligibility() {
      public boolean supports(String r) { return supported.contains(r); }
      public boolean allowed(UUID id, String r) { return eligible; }
    };
    var settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(7), 5, Duration.ofMinutes(15),
        10, Duration.ofMinutes(1), 10, Duration.ofMinutes(1));
    service = new AuthSessionService(db.source, authentication, signer, "issuer", "audience",
        Clock.fixed(NOW, ZoneOffset.UTC), settings, List.of(policy), List.of(), pins, List.of(signIns::add));
  }

  private AuthFailure refusedByCard(String pin) {
    return assertThrows(AuthFailure.class, () -> service.signInWithCard(account, pin));
  }

  private String counterWrite() {
    return db.log.stream().filter(l -> l.startsWith("UPDATE users SET failed_pin_attempts")).findFirst().orElseThrow();
  }

  private String auditAction() {
    var audit = db.writes("INSERT INTO identity_auth_events").getFirst();
    return audit.substring(audit.indexOf('[')).split(", ")[2];
  }

  /** The statements without their parameters, in order. */
  private List<String> statements() {
    return db.log.stream().map(l -> l.contains(" [") ? l.substring(0, l.indexOf(" [")) : l).toList();
  }

  @Test
  void theRightPinSignsInWithTheSameSessionAsThePhone() {
    var result = service.signInWithCard(account, RIGHT);
    assertTrue(result.ok());
    assertEquals(account, result.account().id());
    assertEquals("MEMBER", result.account().role());
    assertEquals("access-token", result.session().accessToken());
    assertNotNull(result.session().refreshToken());
    assertEquals("bearer", result.session().tokenType());
    assertEquals(NOW.plus(Duration.ofDays(7)), result.session().refreshExpiresAt());
    assertEquals(1, db.writes("UPDATE users SET failed_pin_attempts=0,locked_until=NULL").size());
    assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size(), "the earlier sessions end");
    assertEquals(1, db.writes("INSERT INTO identity_sessions").size());
    assertEquals(1, db.writes("INSERT INTO identity_refresh_tokens").size());
    assertEquals("commit", db.log.getLast());
  }

  @Test
  void onlyASuccessfulSignInTellsTheEarlierPhonesToStop() {
    refusedByCard("000000");
    assertEquals(List.of(), signIns);
    service.signInWithCard(account, RIGHT);
    service.login(PHONE, RIGHT);
    assertEquals(List.of(account, account), signIns);
  }

  @Test
  void theCardPathWritesWhatThePhonePathWrites() {
    service.signInWithCard(account, RIGHT);
    var byCard = statements();
    var cardAudit = auditAction();
    db.log.clear();
    service.login(PHONE, RIGHT);
    assertEquals(byCard, statements(), "one code path: the same statements in the same order");
    assertEquals("LOGIN_SUCCESS_CARD", cardAudit);
    assertEquals("LOGIN_SUCCESS", auditAction());
  }

  @Test
  void aWrongPinCountsOnTheSameCounterAsThePhoneAndIsAuditedAsACardFailure() {
    failed = 1;
    var byCard = refusedByCard("000000");
    assertEquals(401, byCard.status());
    assertEquals("INVALID_CREDENTIALS", byCard.code());
    assertTrue(counterWrite().contains("[2"), counterWrite());
    assertEquals("LOGIN_FAILURE_CARD", auditAction());
    assertEquals("commit", db.log.getLast(), "the counter is committed before the refusal");
    assertFalse(db.log.contains("rollback"));
    var cardStatements = statements();

    db.log.clear();
    var byPhone = assertThrows(AuthFailure.class, () -> service.login(PHONE, "000000"));
    assertEquals(byCard.status(), byPhone.status());
    assertEquals(byCard.code(), byPhone.code());
    assertEquals(cardStatements, statements());
    assertTrue(counterWrite().contains("[2"));
    assertEquals("LOGIN_FAILURE", auditAction());
  }

  @Test
  void theFifthWrongPinLocksTheAccountForBothWays() {
    failed = 4;
    var locked = refusedByCard("000000");
    assertEquals(423, locked.status());
    assertEquals("ACCOUNT_LOCKED", locked.code());
    assertTrue(locked.retrySeconds() > 0);
    assertTrue(counterWrite().contains("[5"), counterWrite());
    assertTrue(counterWrite().contains(Timestamp.from(NOW.plus(Duration.ofMinutes(15))).toString()), counterWrite());
    assertEquals("LOGIN_LOCKED_CARD", auditAction());

    // What the database now holds is what a phone sign-in meets.
    failed = 5;
    lockedUntil = NOW.plus(Duration.ofMinutes(15));
    db.log.clear();
    var byPhone = assertThrows(AuthFailure.class, () -> service.login(PHONE, RIGHT));
    assertEquals(423, byPhone.status());
    var byCard = refusedByCard(RIGHT);
    assertEquals(423, byCard.status(), "a right PIN does not open a locked account by card either");
    assertTrue(db.log.stream().noneMatch(l -> l.startsWith("INSERT INTO identity_sessions")));
  }

  @Test
  void aLockThatHasEndedStartsTheCountAgain() {
    failed = 5;
    lockedUntil = NOW.minusSeconds(1);
    assertEquals(401, refusedByCard("000000").status());
    assertTrue(counterWrite().contains("[1"), counterWrite());
  }

  @Test
  void aRightPinWhileLockedWritesNothingAndDoesNotCheckThePin() {
    failed = 5;
    lockedUntil = NOW.plusSeconds(60);
    assertEquals(423, refusedByCard(RIGHT).status());
    assertTrue(db.log.stream().noneMatch(l -> l.startsWith("UPDATE") || l.startsWith("INSERT")));
    verifyNoInteractions(authentication);
  }

  @Test
  void anAccountThatMayNotSignInByPhoneMayNotByCardEither() {
    status = "PENDING";
    assertEquals(401, refusedByCard(RIGHT).status());
    status = "SUSPENDED";
    assertEquals(401, refusedByCard(RIGHT).status());
    status = "ACTIVE";
    role = "PARTNER"; // no policy supports the role
    assertEquals(401, refusedByCard(RIGHT).status());
    role = "MEMBER";
    eligible = false;
    var refused = refusedByCard(RIGHT);
    assertEquals(401, refused.status());
    assertEquals("INVALID_CREDENTIALS", refused.code());
    assertTrue(db.log.stream().noneMatch(l -> l.startsWith("INSERT INTO identity_sessions")));
  }

  @Test
  void onlyAMemberSignsInWithACardEvenWhenAnotherRoleHasAnEligibilityPolicyAndTheRightPin() {
    supported = Set.of("MEMBER", "FAMILY_MEMBER", "PARTNER");
    for (String other : List.of("FAMILY_MEMBER", "PARTNER")) {
      role = other;
      db.log.clear();
      var refused = refusedByCard(RIGHT);
      assertEquals(401, refused.status(), other);
      assertEquals("INVALID_CREDENTIALS", refused.code(), other);
      assertTrue(db.log.stream().noneMatch(l -> l.startsWith("UPDATE") || l.startsWith("INSERT")), other + " writes nothing");
    }
    // The refusal costs the same hash as an unknown card and never checks the account's own PIN.
    var checked = org.mockito.ArgumentCaptor.forClass(org.springframework.security.core.Authentication.class);
    verify(authentication, times(2)).authenticate(checked.capture());
    assertTrue(checked.getAllValues().stream().noneMatch(a -> PHONE.equals(a.getName())));
    role = "MEMBER";
    assertTrue(service.signInWithCard(account, RIGHT).ok(), "a MEMBER still signs in");
  }

  @Test
  void anAccountThatDoesNotExistFailsLikeAnUnknownPhoneAndCountsNothing() {
    db.rows = sql -> List.of();
    var refused = refusedByCard(RIGHT);
    assertEquals(401, refused.status());
    assertEquals("INVALID_CREDENTIALS", refused.code());
    verify(authentication).authenticate(any()); // the same PIN check an unknown phone costs
    assertTrue(db.log.stream().noneMatch(l -> l.startsWith("UPDATE") || l.startsWith("INSERT")));
  }

  @Test
  void anUnknownCardSpendsThePinCheckOfARealAttemptAndFailsLikeAnUnknownPhone() {
    var refused = assertThrows(AuthFailure.class, () -> service.rejectUnknownCard(RIGHT));
    assertEquals(401, refused.status());
    assertEquals("INVALID_CREDENTIALS", refused.code());
    var checked = org.mockito.ArgumentCaptor.forClass(org.springframework.security.core.Authentication.class);
    verify(authentication).authenticate(checked.capture());
    assertNotEquals(PHONE, checked.getValue().getName(), "no account is looked up, so only the hash is spent");
    assertTrue(db.log.isEmpty(), "no counter, no audit, no session");
    assertTrue(db.queries.isEmpty());

    db.rows = sql -> List.of();
    var unknownPhone = assertThrows(AuthFailure.class, () -> service.login("+12025550199", RIGHT));
    assertEquals(refused.status(), unknownPhone.status());
    assertEquals(refused.code(), unknownPhone.code());
  }

  @Test
  void aCallerTransactionWouldRollTheCounterBackSoItIsRefused() {
    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      assertThrows(IllegalStateException.class, () -> service.signInWithCard(account, RIGHT));
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    assertTrue(db.log.isEmpty());
  }
}
