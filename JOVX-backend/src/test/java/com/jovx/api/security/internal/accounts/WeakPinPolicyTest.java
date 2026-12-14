package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.WeakPinException;
import com.jovx.api.security.internal.recovery.RecoveryCodes;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;
import java.util.function.Consumer;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The weak-PIN policy: the list, the single creation policy, and that every command that stores a PIN a
 * person chose refuses a weak one before it writes anything. Sign-in and confirmation never ask the policy.
 */
class WeakPinPolicyTest {
  /** Exactly the owner's list of 2026-12-14. Written out again here on purpose: a change to it must fail this test. */
  static final List<String> THE_TWENTY = List.of(
      "000000", "111111", "222222", "333333", "444444", "555555", "666666", "777777", "888888", "999999",
      "012345", "123456", "234567", "345678", "456789",
      "987654", "876543", "765432", "654321", "543210");
  static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  static final String WEAK = "123456";
  static final String NORMAL = "048291";

  private final RecordedDatabase db = new RecordedDatabase();
  private final SixDigitPinEncoder encoder = new SixDigitPinEncoder();
  private final TransactionTemplate tx = new TransactionTemplate(new JdbcTransactionManager(db.source));
  private final UUID account = UUID.randomUUID();

  // ---- the list ----

  @Test
  void theTwentyAreRefusedAndNothingElseIs() {
    assertEquals(20, THE_TWENTY.size());
    for (String pin : THE_TWENTY) {
      assertTrue(WeakPins.isWeak(pin), pin);
      assertThrows(WeakPinException.class, () -> SixDigitPinEncoder.validateForCreation(pin), pin);
    }
    // Every other six-digit PIN passes, which also proves the list is exactly these twenty.
    int accepted = 0;
    for (int i = 0; i < 1_000_000; i++) {
      String pin = String.format("%06d", i);
      if (THE_TWENTY.contains(pin)) continue;
      if (WeakPins.isWeak(pin)) fail(pin + " is refused but not on the owner's list");
      accepted++;
    }
    assertEquals(1_000_000 - 20, accepted);
  }

  @ParameterizedTest
  @ValueSource(strings = {"123457", "112233", "135790", "000001", "100000", "012346", "111112", "654322", "987655",
      "567890", "121212", "048291"})
  void neighboursAreAccepted(String pin) {
    assertFalse(WeakPins.isWeak(pin));
    assertDoesNotThrow(() -> SixDigitPinEncoder.validateForCreation(pin));
  }

  @ParameterizedTest
  @ValueSource(strings = {"12345", "1234567", " 123456", "123456 ", "12a456", "١٢٣٤٥٦", "", "11111", "1111111"})
  void malformedInputIsStillTheMalformedErrorNotTheWeakOne(String input) {
    var failure = assertThrows(RuntimeException.class, () -> SixDigitPinEncoder.validateForCreation(input));
    assertInstanceOf(IllegalArgumentException.class, failure, input);
    assertNotEquals(WeakPinException.class, failure.getClass());
  }

  @Test
  void aMissingPinIsMalformedAndTheListNeverAnswersForIt() {
    assertThrows(IllegalArgumentException.class, () -> SixDigitPinEncoder.validateForCreation(null));
    assertFalse(WeakPins.isWeak(null));
  }

  @Test
  void theRefusalNeverCarriesThePin() {
    var failure = assertThrows(WeakPinException.class, () -> SixDigitPinEncoder.validateForCreation(WEAK));
    assertEquals("PIN_TOO_WEAK", failure.getMessage());
    assertEquals("PIN_TOO_WEAK", WeakPinException.CODE);
    assertFalse(String.valueOf(failure).contains(WEAK));
    assertNull(failure.getCause());
  }

  @Test
  void hashingAndComparingStayOutsideThePolicy() {
    // Sign-in compares, and the timing protection hashes a dummy secret: neither may ask the list.
    String stored = encoder.encode(WEAK);
    assertTrue(stored.startsWith("{bcrypt}"));
    assertTrue(encoder.matches(WEAK, stored), "an account that already has a weak PIN keeps signing in");
    assertFalse(encoder.matches("123457", stored));
    assertDoesNotThrow(() -> encoder.encode("not a pin at all"));
  }

  // ---- every command that stores a chosen PIN ----

  private void refusedAndNothingWritten(String what, Consumer<String> command) {
    db.log.clear();
    var failure = assertThrows(WeakPinException.class, () -> command.accept(WEAK), what);
    assertEquals("PIN_TOO_WEAK", failure.getMessage(), what);
    assertTrue(db.writes("INSERT").isEmpty(), what + " " + db.log);
    assertTrue(db.writes("UPDATE").isEmpty(), what + " " + db.log);
    assertFalse(String.join("\n", db.log).contains(WEAK), what);
    db.log.clear();
  }

  @Test
  void theMembersFirstPinAtTheCardClaim() {
    var codes = mock(RecoveryCodes.class);
    when(codes.present(account)).thenReturn(true);
    var members = new MemberProvisioning(db.source, encoder, Clock.fixed(NOW, ZoneOffset.UTC), codes);
    db.rows = sql -> List.<Object[]>of(new Object[] {MemberProvisioning.UNSET_PREFIX + "00"});
    refusedAndNothingWritten("claim", pin -> tx.execute(s -> members.claim(account, pin)));
    assertEquals(0, db.queries.size(), "refused before the account is even read");

    assertTrue(tx.execute(s -> members.claim(account, NORMAL)).isEmpty());
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size());
    assertTrue(db.writes("status='ACTIVE'").getFirst().contains("{bcrypt}"));
  }

  @Test
  void anAdministratorsResetOfAMembersPin() {
    var members = new MemberProvisioning(db.source, encoder, Clock.fixed(NOW, ZoneOffset.UTC), mock(RecoveryCodes.class));
    db.rows = sql -> List.<Object[]>of(new Object[] {"ACTIVE"});
    refusedAndNothingWritten("member reset", pin -> tx.executeWithoutResult(s -> members.resetPin(account, pin)));

    tx.executeWithoutResult(s -> members.resetPin(account, NORMAL));
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size());
    assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size());
  }

  @Test
  void theHoldersNewFamilyAccount() {
    var family = new FamilyProvisioning(db.source, encoder);
    refusedAndNothingWritten("family create", pin -> tx.execute(s -> family.create("Sara", "+12025550101", pin)));

    tx.execute(s -> family.create("Sara", "+12025550101", NORMAL));
    assertEquals(1, db.writes("INSERT INTO users").size());
  }

  @Test
  void theHoldersReplacementOfAFamilyMembersPin() {
    var family = new FamilyProvisioning(db.source, encoder);
    refusedAndNothingWritten("family reset", pin -> tx.executeWithoutResult(s -> family.resetPin(account, pin, NOW)));

    tx.executeWithoutResult(s -> family.resetPin(account, NORMAL, NOW));
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size());
    assertEquals(1, db.writes("UPDATE identity_sessions SET revoked_at").size());
  }

  @Test
  void aNewPartnerAndAnAdministratorsResetOfAPartnersPin() {
    var store = new JdbcAccountStore(db.source, encoder);
    var partners = new PartnerProvisioning(store, db.source, encoder, Clock.fixed(NOW, ZoneOffset.UTC));
    refusedAndNothingWritten("partner create", pin -> tx.execute(s -> partners.createPending("Owner", "+12025550102", pin)));
    db.rows = sql -> List.<Object[]>of(new Object[] {"ACTIVE"});
    refusedAndNothingWritten("partner reset", pin -> tx.executeWithoutResult(s -> partners.resetPin(account, pin)));

    tx.executeWithoutResult(s -> partners.resetPin(account, NORMAL));
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size());
    tx.execute(s -> partners.createPending("Owner", "+12025550102", NORMAL));
    assertEquals(1, db.writes("INSERT INTO users").size());
  }

  @Test
  void aNewEmployeeAndTheReplacementOfAnEmployeesPin() {
    var store = new JdbcAccountStore(db.source, encoder);
    var employees = new EmployeeProvisioning(store, db.source, encoder, Clock.fixed(NOW, ZoneOffset.UTC));
    refusedAndNothingWritten("employee create", pin -> tx.execute(s -> employees.create("Cashier", "+12025550103", pin)));
    db.rows = sql -> List.<Object[]>of(new Object[] {account.toString()});
    refusedAndNothingWritten("employee pin", pin -> tx.executeWithoutResult(s -> employees.changePin(account, pin)));

    tx.executeWithoutResult(s -> employees.changePin(account, NORMAL));
    assertEquals(1, db.writes("UPDATE users SET pin_hash=?").size());
    tx.execute(s -> employees.create("Cashier", "+12025550103", NORMAL));
    assertEquals(1, db.writes("INSERT INTO users").size());
  }

  @Test
  void theAccountStoreRefusesAWeakPinForEveryRoleItCreates() {
    var store = new JdbcAccountStore(db.source, encoder);
    for (var role : AccountRole.values())
      refusedAndNothingWritten("store " + role, pin -> store.create(UUID.randomUUID(), "Test person", "+12025550104", role, pin));
    refusedAndNothingWritten("pending partner", pin -> store.createPendingPartner(UUID.randomUUID(), "Owner", "+12025550104", pin));

    store.create(UUID.randomUUID(), "Test person", "+12025550104", AccountRole.ADMIN, NORMAL);
    assertEquals(1, db.writes("INSERT INTO users").size());
  }

  @Test
  void theNameIsCheckedBeforeThePinAndThePinBeforeThePhone() {
    var store = new JdbcAccountStore(db.source, encoder);
    assertThrows(IllegalArgumentException.class,
        () -> store.create(UUID.randomUUID(), " ", "+12025550104", AccountRole.ADMIN, WEAK), "the name comes first");
    assertThrows(WeakPinException.class,
        () -> store.create(UUID.randomUUID(), "Name", "not a phone", AccountRole.ADMIN, WEAK));
  }

  @Test
  void aStoredWeakPinStillAuthenticatesAndTheCommandsDoNotReadIt() {
    // R3: the hash of an old weak PIN is inserted directly; sign-in goes through the provider's comparison only.
    String stored = encoder.encode(WEAK);
    var principal = new AccountPrincipal(account, "+12025550105", stored, AccountRole.MEMBER, true);
    var provider = new org.springframework.security.authentication.dao.DaoAuthenticationProvider(
        username -> principal);
    provider.setPasswordEncoder(encoder);
    var result = provider.authenticate(
        org.springframework.security.authentication.UsernamePasswordAuthenticationToken.unauthenticated("+12025550105", WEAK));
    assertTrue(result.isAuthenticated());
    assertThrows(org.springframework.security.core.AuthenticationException.class, () -> provider.authenticate(
        org.springframework.security.authentication.UsernamePasswordAuthenticationToken.unauthenticated("+12025550105", "123457")));
  }
}
