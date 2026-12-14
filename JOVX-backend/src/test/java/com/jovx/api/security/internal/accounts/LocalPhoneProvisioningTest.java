package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.security.RecordedDatabase;
import com.jovx.api.security.api.FamilyAccounts;
import com.jovx.api.security.api.MemberAccounts;
import com.jovx.api.security.api.PrintedRecoveryCode;
import com.jovx.api.security.internal.recovery.RecoveryCodes;
import java.time.*;
import java.util.*;
import java.util.regex.Pattern;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Accounts made with a phone typed in the Syrian local format store the E.164 key, and the unique key
 * refuses the same number typed another way (owner decision 2026-12-14). The database's unique index is
 * stood in for by a set of the stored phones; the real index is covered by SecurityPostgresTest.
 */
class LocalPhoneProvisioningTest {
  private static final String KEY = "+963999852741";
  private static final Pattern STORED = Pattern.compile("^INSERT INTO users .* \\[[^,]+, [^,]+, ([^,]+),");
  private final RecordedDatabase db = new RecordedDatabase();
  private final SixDigitPinEncoder pins = mock(SixDigitPinEncoder.class);
  private final PasswordEncoder encoder = mock(PasswordEncoder.class);
  private final RecoveryCodes codes = mock(RecoveryCodes.class);
  private final FamilyProvisioning family = new FamilyProvisioning(db.source, pins);
  private final MemberProvisioning members =
      new MemberProvisioning(db.source, pins, Clock.fixed(Instant.parse("2026-12-14T09:00:00Z"), ZoneOffset.UTC), codes);
  private final JdbcAccountStore store = new JdbcAccountStore(db.source, encoder);
  private final TransactionTemplate tx = new TransactionTemplate(new JdbcTransactionManager(db.source));
  private final Set<String> unique = new HashSet<>();

  @BeforeEach
  void theUniqueKeyOfTheUsersTable() {
    when(pins.encode("048291")).thenReturn("{bcrypt}pin");
    when(encoder.encode("048291")).thenReturn("{bcrypt}pin");
    db.updates = sql -> {
      var written = STORED.matcher(db.log.getLast());
      if (written.find() && !unique.add(written.group(1))) throw new DuplicateKeyException("users_phone");
      return 1;
    };
  }

  private String storedPhone(int insert) {
    var matcher = STORED.matcher(db.writes("INSERT INTO users").get(insert));
    assertTrue(matcher.find(), db.writes("INSERT INTO users").get(insert));
    return matcher.group(1);
  }

  @Test
  void aFamilyAccountTypedLocallyIsStoredAsE164AndTheSameNumberInAnotherSpellingIsRefused() {
    tx.execute(s -> family.create("Sara", "0999852741", "048291"));
    assertEquals(KEY, storedPhone(0));
    for (String again : List.of("999852741", "963999852741", "00963999852741", "+963 999 852 741", "٠٩٩٩٨٥٢٧٤١"))
      assertThrows(FamilyAccounts.PhoneAlreadyRegistered.class, () -> tx.execute(s -> family.create("Other", again, "048291")), again);
  }

  @Test
  void aMemberSoldAtTheCounterWithALocalPhoneIsStoredAsE164AndADuplicateIsRefused() {
    var printed = new PrintedRecoveryCode("{bcrypt}printed");
    tx.execute(s -> members.createUnclaimed("Member", "0999 852 741", printed));
    assertEquals(KEY, storedPhone(0));
    assertThrows(MemberAccounts.PhoneAlreadyRegistered.class, () -> tx.execute(s -> members.createUnclaimed("Other", "+963999852741", printed)));
    assertThrows(MemberAccounts.PhoneAlreadyRegistered.class, () -> tx.execute(s -> members.createUnclaimed("Other", "999852741", printed)));
  }

  @Test
  void aPartnerOwnerAndAnEmployeeTypedLocallyAreStoredAsE164AndDuplicatesAreRefused() {
    store.createPendingPartner(UUID.randomUUID(), "Owner", "0999852741", "048291");
    assertEquals(KEY, storedPhone(0));
    assertThrows(DuplicateKeyException.class, () -> store.create(UUID.randomUUID(), "Employee", "963999852741", AccountRole.PARTNER_EMPLOYEE, "048291"));
    store.create(UUID.randomUUID(), "Employee", "0944123456", AccountRole.PARTNER_EMPLOYEE, "048291");
    assertEquals("+963944123456", storedPhone(db.writes("INSERT INTO users").size() - 1), "the refused insert was logged before it");
  }

  @Test
  void aForeignNumberWithoutACountryCodeCreatesNothing() {
    assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> tx.execute(s -> family.create("Sara", "2025550101", "048291")));
    assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> tx.execute(s -> members.createUnclaimed("Member", "2025550101", new PrintedRecoveryCode("h"))));
    assertThrows(InternationalPhone.InvalidPhoneNumber.class, () -> store.create(UUID.randomUUID(), "Employee", "2025550101", AccountRole.PARTNER_EMPLOYEE, "048291"));
    assertTrue(db.writes("INSERT").isEmpty());
  }

  /** The claim and the sale's retry compare what the member typed with the stored phone. */
  @Test
  void theTypedLocalPhoneMatchesTheStoredE164PhoneAtClaimAndRetry() {
    UUID id = UUID.randomUUID();
    db.rows = sql -> List.<Object[]>of(new Object[] {KEY});
    for (String typed : List.of("0999852741", "999852741", "963999852741", "+963999852741", "00963999852741")) {
      assertTrue(members.phoneMatches(id, typed), typed);
      assertTrue(family.phoneMatches(id, typed), typed);
    }
    for (String other : List.of("0999852742", "+971501234567", "2025550101", "not a phone", ""))
      assertFalse(members.phoneMatches(id, other), other);
  }
}
