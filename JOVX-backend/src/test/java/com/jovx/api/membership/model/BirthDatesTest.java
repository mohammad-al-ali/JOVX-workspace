package com.jovx.api.membership.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.membership.model.MembershipModels.BirthDates;
import java.time.Instant;
import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class BirthDatesTest {
  private static final Instant NOON = Instant.parse("2026-11-25T09:00:00Z");

  private static boolean accepted(String date, Instant now) {
    return BirthDates.accepted(LocalDate.parse(date), now);
  }

  @Test
  void onlyDaysBeforeTodayAreAccepted() {
    assertTrue(accepted("1990-05-17", NOON));
    assertTrue(accepted("2026-11-24", NOON));
    assertFalse(accepted("2026-11-25", NOON), "today");
    assertFalse(accepted("2026-11-26", NOON), "future");
  }

  @Test
  void atMostOneHundredAndTwentyYearsAgo() {
    assertTrue(accepted("1906-11-25", NOON), "exactly 120 years");
    assertFalse(accepted("1906-11-24", NOON), "one day older");
    assertFalse(accepted("0001-01-01", NOON));
  }

  @Test
  void todayIsTheDamascusDate() {
    // 21:30 UTC on the 25th is 00:30 on the 26th in Damascus.
    var afterMidnight = Instant.parse("2026-11-25T21:30:00Z");
    assertTrue(accepted("2026-11-25", afterMidnight));
    assertFalse(accepted("2026-11-26", afterMidnight));
    assertFalse(accepted("1906-11-25", afterMidnight));
  }

  @Test
  void leapDayLimitIsExactlyOneHundredAndTwentyYears() {
    var leapDay = Instant.parse("2028-02-29T09:00:00Z");
    assertTrue(accepted("1908-02-29", leapDay));
    assertFalse(accepted("1908-02-28", leapDay));
  }
}
