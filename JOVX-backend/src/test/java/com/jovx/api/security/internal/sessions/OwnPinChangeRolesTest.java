package com.jovx.api.security.internal.sessions;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.LoginEligibility;
import java.sql.Timestamp;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;

/** Who may change the own PIN with the current one: a partner and a family account, nobody else. */
class OwnPinChangeRolesTest {
  private static final Instant NOW = Instant.parse("2026-11-30T09:00:00Z");
  private static final String HASH = "{bcrypt}stored";
  private final UUID account = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final RecordedDatabase db = new RecordedDatabase();
  private final PasswordEncoder pins = mock(PasswordEncoder.class);

  private AuthSessionService serviceFor(String role) {
    db.rows = sql -> sql.contains("FROM users a")
        ? List.<Object[]>of(new Object[] {account.toString(), "+12025550100", role, "ACTIVE", 0, null, HASH})
        : sql.contains("FROM identity_sessions")
            ? List.<Object[]>of(new Object[] {session.toString(), account.toString(), TokenSupport.digest(HASH),
                Timestamp.from(NOW.plusSeconds(3600)), null})
            : List.of();
    when(pins.matches(OK_PIN, HASH)).thenReturn(true);
    when(pins.encode(OK_PIN_2)).thenReturn("{bcrypt}new");
    LoginEligibility everyone = new LoginEligibility() {
      public boolean supports(String r) { return true; }
      public boolean allowed(UUID id, String r) { return true; }
    };
    var settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
        10, Duration.ofMinutes(1), 10, Duration.ofMinutes(1));
    return new AuthSessionService(db.source, mock(AuthenticationManager.class), mock(JwtEncoder.class), "issuer",
        "audience", Clock.fixed(NOW, ZoneOffset.UTC), settings, List.of(everyone), List.of(), pins, List.of());
  }

  @Test
  void aMemberAFamilyAccountAndAPartnerChangeTheirOwnPinAndAreSignedOut() {
    for (String role : List.of("MEMBER", "FAMILY_MEMBER", "PARTNER")) {
      db.log.clear();
      serviceFor(role).changeOwnPin(account, session, OK_PIN, OK_PIN_2);
      assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size(), role);
      assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size(), role);
      assertEquals("commit", db.log.getLast());
    }
  }

  @Test
  void noOtherRoleChangesItsPinThisWay() {
    for (String role : List.of("PARTNER_EMPLOYEE", "ADMIN", "SUPER_ADMIN", "ADMIN_EMPLOYEE")) {
      var refused = assertThrows(AuthFailure.class,
          () -> serviceFor(role).changeOwnPin(account, session, OK_PIN, OK_PIN_2), role);
      assertEquals(403, refused.status());
      assertTrue(db.writes("pin_hash").isEmpty(), role);
    }
  }

  @Test
  void aWrongCurrentPinCountsTowardsTheFamilyAccountsLockout() {
    var refused = assertThrows(AuthFailure.class,
        () -> serviceFor("FAMILY_MEMBER").changeOwnPin(account, session, "000000", OK_PIN_2));
    assertEquals("CURRENT_PIN_INCORRECT", refused.code());
    assertEquals(1, db.writes("UPDATE users SET failed_pin_attempts=?").size());
    assertTrue(db.writes("pin_hash").isEmpty());
  }
}
