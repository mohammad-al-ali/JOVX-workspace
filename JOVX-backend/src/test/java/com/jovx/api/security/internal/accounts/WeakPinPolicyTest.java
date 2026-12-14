package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;
import static com.jovx.api.security.TestPins.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.PinPolicy;
import com.jovx.api.security.api.WeakPinException;
import com.jovx.api.security.internal.recovery.RecoveryCodes;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;
import java.util.function.Consumer;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The weak-PIN policy: the list file, the single creation policy, and that every command that stores a PIN a
 * person chose refuses a weak one before it writes anything. Sign-in and confirmation never ask the policy.
 * No test spells out a refused PIN: the list is read from {@link WeakPins}, so the owner edits that file only.
 */
class WeakPinPolicyTest {
  static final Instant NOW = Instant.parse("2026-12-14T09:00:00Z");
  static final String WEAK = weakPin();
  static final String NORMAL = OK_PIN;

  private final RecordedDatabase db = new RecordedDatabase();
  private final SixDigitPinEncoder encoder = new SixDigitPinEncoder();
  private final TransactionTemplate tx = new TransactionTemplate(new JdbcTransactionManager(db.source));
  private final UUID account = UUID.randomUUID();

  /** Found by searching, so that nothing here names a PIN the owner might add to the list later. */
  private static String aPinNotOnTheList() {
    for (int i = 0; i < 1_000_000; i++) {
      String pin = String.format("%06d", i);
      if (!WeakPins.isWeak(pin)) return pin;
    }
    throw new AssertionError("every six-digit PIN is on the list");
  }

  // ---- the list ----

  @Test
  void theListIsNotEmptyAndEveryEntryCanActuallyBeTyped() {
    assertFalse(WeakPins.all().isEmpty());
    // An entry that is not six digits could never be typed: it would silently never match.
    for (String entry : WeakPins.all())
      assertTrue(entry.matches("[0-9]{6}"), "WeakPins entry \"" + entry + "\" is not exactly six digits, so it can never match a PIN");
  }

  @Test
  void everyEntryIsRefusedByTheQueryAndByTheCreationPolicy() {
    for (String pin : WeakPins.all()) {
      assertTrue(WeakPins.isWeak(pin), pin);
      var failure = assertThrows(WeakPinException.class, () -> SixDigitPinEncoder.validateForCreation(pin), pin);
      assertEquals("PIN_TOO_WEAK", failure.getMessage());
      assertThrows(WeakPinException.class, () -> PinPolicy.requireAcceptableForCreation(pin), pin);
    }
  }

  @Test
  void aSixDigitPinThatIsNotOnTheListIsAccepted() {
    String pin = aPinNotOnTheList();
    assertFalse(WeakPins.isWeak(pin));
    assertDoesNotThrow(() -> SixDigitPinEncoder.validateForCreation(pin));
    assertDoesNotThrow(() -> PinPolicy.requireAcceptableForCreation(pin));
    for (String fixture : List.of(OK_PIN, OK_PIN_2, OK_PIN_3, OK_PIN_4, OK_PIN_5, OK_PIN_6, OK_PIN_7, OK_PIN_8, OK_PIN_9))
      assertDoesNotThrow(() -> SixDigitPinEncoder.validateForCreation(fixture), fixture);
  }

  @Test
  void theAccessorIsReadOnly() {
    assertThrows(UnsupportedOperationException.class, () -> WeakPins.all().add("not mine"));
    assertThrows(UnsupportedOperationException.class, () -> WeakPins.all().remove(WEAK));
  }

  @Test
  void malformedInputIsStillTheMalformedErrorNotTheWeakOne() {
    // Built from a refused entry, so a weak-looking value that is not six digits is malformed, never weak.
    for (String input : List.of(WEAK.substring(1), WEAK + "0", " " + WEAK, WEAK + " ", WEAK.substring(1) + "a",
        "", "١٢٣٤٥٦")) {
      var failure = assertThrows(RuntimeException.class, () -> SixDigitPinEncoder.validateForCreation(input), input);
      assertInstanceOf(IllegalArgumentException.class, failure, input);
      assertNotEquals(WeakPinException.class, failure.getClass());
      assertThrows(IllegalArgumentException.class, () -> PinPolicy.requireAcceptableForCreation(input), input);
    }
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
    assertFalse(encoder.matches(aPinNotOnTheList(), stored));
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
        org.springframework.security.authentication.UsernamePasswordAuthenticationToken.unauthenticated("+12025550105", aPinNotOnTheList())));
  }
}
