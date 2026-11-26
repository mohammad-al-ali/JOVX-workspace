package com.jovx.api.membership.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.membership.model.MembershipModels.*;
import java.time.Duration;
import java.time.Instant;
import org.junit.jupiter.api.Test;

class MembershipTermsTest {
  @Test
  void termsUseDamascusCalendarMonths() {
    // 2026-01-31 10:00 Damascus (+03:00) plus one month is the end of February.
    var start = Instant.parse("2026-01-31T07:00:00Z");
    assertEquals(Instant.parse("2026-02-28T07:00:00Z"), Terms.end(start, 1));
    assertEquals(Instant.parse("2026-07-31T07:00:00Z"), Terms.end(start, 6));
    assertThrows(IllegalArgumentException.class, () -> Terms.end(start, 0));
  }

  @Test
  void renewalKeepsRemainingDaysOrStartsNowWhenExpired() {
    var now = Instant.parse("2026-11-18T09:00:00Z");
    var later = Instant.parse("2026-12-01T09:00:00Z");
    var earlier = Instant.parse("2026-11-01T09:00:00Z");
    assertEquals(later, Terms.renewalStart(now, later));
    assertEquals(now, Terms.renewalStart(now, earlier));
    assertEquals(now, Terms.renewalStart(now, now));
  }

  @Test
  void stateEndsExactlyAtExpiry() {
    var expiry = Instant.parse("2026-12-01T09:00:00Z");
    assertEquals(MembershipState.ACTIVE, Terms.state(expiry.minusSeconds(1), expiry));
    assertEquals(MembershipState.EXPIRED, Terms.state(expiry, expiry));
  }

  @Test
  void daysRemainingRoundsAStartedDayUpAndIsZeroOnlyWhenExpired() {
    var expiry = Instant.parse("2026-12-10T09:00:00Z");
    assertEquals(0, Terms.daysRemaining(expiry.plus(Duration.ofDays(3)), expiry));
    assertEquals(0, Terms.daysRemaining(expiry, expiry), "expiry itself is already expired");
    assertEquals(1, Terms.daysRemaining(expiry.minusNanos(1_000), expiry));
    assertEquals(1, Terms.daysRemaining(expiry.minus(Duration.ofDays(1)), expiry), "exactly one day");
    assertEquals(2, Terms.daysRemaining(expiry.minus(Duration.ofDays(1)).minusSeconds(1), expiry));
    assertEquals(7, Terms.daysRemaining(expiry.minus(Duration.ofDays(7)), expiry));
    assertEquals(8, Terms.daysRemaining(expiry.minus(Duration.ofDays(7)).minusSeconds(1), expiry));
    // 23:59 to 00:01 Damascus crosses midnight but is still within one day.
    assertEquals(1, Terms.daysRemaining(Instant.parse("2026-12-09T20:59:00Z"), Instant.parse("2026-12-09T21:01:00Z")));
  }

  @Test
  void daysRemainingCountsDamascusCalendarDaysAcrossAClockChange() {
    // On 2021-10-29 Damascus moved from +03:00 to +02:00: that calendar day lasted 25 hours.
    var noonBefore = Instant.parse("2021-10-28T09:00:00Z");
    var noonAfter = Instant.parse("2021-10-29T10:00:00Z");
    assertEquals(1, Terms.daysRemaining(noonBefore, noonAfter));
    assertEquals(2, Terms.daysRemaining(noonBefore, noonAfter.plusSeconds(1)));
  }

  @Test
  void aFreshTermStartsWithItsFullCalendarLength() {
    var start = Instant.parse("2026-01-31T07:00:00Z");
    assertEquals(28, Terms.daysRemaining(start, Terms.end(start, 1)));
    assertEquals(365, Terms.daysRemaining(start, Terms.end(start, 12)));
  }

  @Test
  void typedMemberNumberIsCanonicalAndNeverAPhone() {
    assertEquals("JVX-000042", Terms.typedMemberNumber("JVX-000042"));
    assertEquals("JVX-000042", Terms.typedMemberNumber("  jvx 42 "));
    assertEquals("JVX-000042", Terms.typedMemberNumber("Jvx000042"));
    assertEquals("JVX-000042", Terms.typedMemberNumber("JVX-٠٠٠٠٤٢"), "Arabic-Indic digits from an Arabic keyboard");
    assertEquals("JVX-1234567", Terms.typedMemberNumber("jvx-1234567"));
    assertNull(Terms.typedMemberNumber("0944123456"), "a local phone is not a member number");
    assertNull(Terms.typedMemberNumber("000042"), "the prefix is required");
    assertNull(Terms.typedMemberNumber("JVX-0"));
    assertNull(Terms.typedMemberNumber("JVX-"));
    assertNull(Terms.typedMemberNumber("JVX-42 OR 1=1"));
    assertNull(Terms.typedMemberNumber("JVXC-ABCD1234"), "a card code is not a member number");
    assertNull(Terms.typedMemberNumber(null));
  }

  @Test
  void memberNumbersAndCardCodes() {
    assertEquals("JVX-000042", Terms.memberNumber(42));
    assertEquals("JVX-1234567", Terms.memberNumber(1_234_567));
    assertEquals("JVXC-ABCD1234", Terms.cardCode("  JVXC-ABCD1234 "));
    assertEquals("KpdvPmdCaP+QxJrw==", Terms.cardCode(" KpdvPmdCaP+QxJrw== "), "Base64 from the printed PDF417");
    assertEquals("ab/cd+ef==", Terms.cardCode("ab/cd+ef=="));
    assertNull(Terms.cardCode("bad code"));
    assertNull(Terms.cardCode("abc"));
    assertNull(Terms.cardCode(null));
    assertEquals("•••• 1234", Terms.maskedCode("JVXC-ABCD1234"));
  }
}
