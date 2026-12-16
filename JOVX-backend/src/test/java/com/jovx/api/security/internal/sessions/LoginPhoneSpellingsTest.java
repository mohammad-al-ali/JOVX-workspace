package com.jovx.api.security.internal.sessions;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.LoginEligibility;
import com.jovx.api.security.api.LoginIdentifier;
import java.time.*;
import java.util.*;
import java.util.regex.Pattern;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtEncoder;

/**
 * Sign-in with every way a Syrian member types the phone (owner decision 2026-12-14), over a recorded JDBC
 * connection: one account is read, one failure counter is kept, and an identifier that is not a phone still
 * reaches the module that owns it (the member number).
 */
class LoginPhoneSpellingsTest {
  private static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  private static final String STORED_PHONE = "+963999852741";
  private static final String PIN = "048291";
  private static final String HASH = "{bcrypt}stored";
  private static final List<String> SPELLINGS =
      List.of("+963999852741", "00963999852741", "0999852741", "999852741", "963999852741", "0999 852 741", "٠٩٩٩٨٥٢٧٤١");
  private static final Pattern FAILED_COUNT = Pattern.compile("^UPDATE users SET failed_pin_attempts=\\?.* \\[(\\d+), ([^,]*),");

  private final RecordedDatabase db = new RecordedDatabase();
  private final AuthenticationManager authentication = mock(AuthenticationManager.class);
  private final UUID account = UUID.randomUUID();
  private final UUID memberNumberAccount = UUID.randomUUID();
  private final List<String> askedModule = new ArrayList<>();
  private int failed;
  private boolean locked;
  private AuthSessionService service;

  @BeforeEach
  void aMemberStoredWithTheE164Phone() {
    db.rows = sql -> {
      if (!sql.contains("FROM users a")) return List.of();
      String lookup = db.queries.getLast();
      boolean byPhone = lookup.contains("a.phone_e164=?");
      boolean byId = lookup.contains("a.id=?");
      boolean mine = byPhone ? lookup.endsWith("[" + STORED_PHONE + "]") : byId && lookup.endsWith("[" + account + "]");
      boolean theOther = byId && lookup.endsWith("[" + memberNumberAccount + "]");
      if (!mine && !theOther) return List.of();
      return List.<Object[]>of(new Object[] {(mine ? account : memberNumberAccount).toString(), STORED_PHONE, "MEMBER", "ACTIVE", failed,
          locked ? java.sql.Timestamp.from(NOW.plusSeconds(900)) : null, HASH});
    };
    db.updates = sql -> {
      var counter = FAILED_COUNT.matcher(db.log.getLast());
      if (counter.find()) { failed = Integer.parseInt(counter.group(1)); locked = !"null".equals(counter.group(2)); }
      return 1;
    };
    when(authentication.authenticate(any())).thenAnswer(i -> {
      var token = (UsernamePasswordAuthenticationToken) i.getArgument(0);
      if (!PIN.equals(token.getCredentials()) || !STORED_PHONE.equals(token.getPrincipal())) throw new BadCredentialsException("no");
      return token;
    });
    var signer = mock(JwtEncoder.class);
    when(signer.encode(any())).thenReturn(Jwt.withTokenValue("access").header("alg", "RS256").subject("s").build());
    LoginEligibility members = new LoginEligibility() {
      public boolean supports(String role) { return "MEMBER".equals(role); }
      public boolean allowed(UUID id, String role) { return true; }
    };
    // What membership's identifier does for a member number: it answers for JVX-<digits> and for nothing else.
    LoginIdentifier memberNumber = identifier -> {
      askedModule.add(identifier);
      return Pattern.compile("[Jj][Vv][Xx][\\s-]?\\p{Nd}{1,15}").matcher(identifier.strip()).matches()
          ? Optional.of(memberNumberAccount) : Optional.empty();
    };
    var settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
        10, Duration.ofMinutes(1), 10, Duration.ofMinutes(1));
    var pins = mock(PasswordEncoder.class);
    service = new AuthSessionService(db.source, authentication, signer, "issuer", "audience",
        Clock.fixed(NOW, ZoneOffset.UTC), settings, List.of(members), List.of(memberNumber), pins, List.of());
  }

  @Test
  void everySpellingSignsInToTheSameAccount() {
    for (String typed : SPELLINGS) {
      var result = service.login(typed, PIN);
      assertTrue(result.ok(), typed);
      assertEquals(account, result.account().id(), typed);
    }
    var lookups = db.queries.stream().filter(q -> q.contains("a.phone_e164=?")).toList();
    assertEquals(SPELLINGS.size(), lookups.size());
    assertTrue(lookups.stream().allMatch(q -> q.endsWith("[" + STORED_PHONE + "]")), lookups.toString());
    assertTrue(askedModule.isEmpty(), "a valid phone never goes to the member-number resolver");
  }

  @Test
  void wrongPinsInDifferentSpellingsCountOnOneCounterAndLockTheAccount() {
    for (int attempt = 1; attempt <= 4; attempt++) {
      var refused = assertThrows(AuthFailure.class, () -> service.login(SPELLINGS.get(failed % SPELLINGS.size()), "000000"));
      assertEquals("INVALID_CREDENTIALS", refused.code());
      assertEquals(attempt, failed, "one counter, whatever the spelling");
    }
    var locked = assertThrows(AuthFailure.class, () -> service.login("0999852741", "000000"));
    assertEquals("ACCOUNT_LOCKED", locked.code());
    assertEquals(5, failed);
    // The right PIN, typed in yet another spelling, does not get past the lock.
    assertEquals("ACCOUNT_LOCKED", assertThrows(AuthFailure.class, () -> service.login("999852741", PIN)).code());
    // Every counter write is for the one account.
    assertTrue(db.writes("UPDATE users SET failed_pin_attempts").stream().allMatch(w -> w.endsWith(account + "]")));
  }

  @Test
  void memberNumbersStillFallThroughToTheModule() {
    for (String typed : List.of("JVX-000042", "jvx 42", "Jvx000042", "JVX-٠٠٠٠٤٢", "  JVX-42  ", "jvx-1234567")) {
      var result = service.login(typed, PIN);
      assertTrue(result.ok(), typed);
      assertEquals(memberNumberAccount, result.account().id(), typed);
    }
    assertEquals(6, askedModule.size());
  }

  @Test
  void anIdentifierThatIsNeitherAPhoneNorAMemberNumberIsRefusedAlike() {
    for (String typed : List.of("12345", "not-a-phone", "0599985", "+12025550101", "2025550101", "")) {
      assertEquals("INVALID_CREDENTIALS", assertThrows(AuthFailure.class, () -> service.login(typed, PIN)).code(), typed);
    }
    assertEquals(0, failed);
  }
}
