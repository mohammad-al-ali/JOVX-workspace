package com.jovx.api.partners.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.partners.model.PartnerModels.StoreHours;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;

/** "Open now" (owner decisions 2026-12-04): Damascus local time, overnight hours, closed days, no hours. */
class StoreOpeningTest {
  // 2026-12-04 is a Friday (ISO weekday 5); the day before is Thursday (4).
  static final LocalDate FRIDAY = LocalDate.of(2026, 12, 4);

  static StoreHours open(int weekday, String opens, String closes) {
    return new StoreHours(weekday, false, LocalTime.parse(opens), LocalTime.parse(closes));
  }

  static StoreHours closed(int weekday) {
    return new StoreHours(weekday, true, null, null);
  }

  /** Every day the same hours. */
  static List<StoreHours> daily(String opens, String closes) {
    var week = new ArrayList<StoreHours>();
    for (int d = 1; d <= 7; d++) week.add(open(d, opens, closes));
    return week;
  }

  static boolean at(List<StoreHours> week, String time) {
    return StoreOpening.openAt(week, FRIDAY.atTime(LocalTime.parse(time)));
  }

  @Test
  void dayHoursIncludeTheOpeningAndExcludeTheClosingTime() {
    var week = daily("09:00", "17:00");
    assertFalse(at(week, "08:59"));
    assertTrue(at(week, "09:00"));
    assertTrue(at(week, "16:59"));
    assertFalse(at(week, "17:00"));
    assertFalse(at(week, "23:30"));
  }

  @Test
  void hoursPastMidnightRunIntoTheNextDay() {
    var week = daily("18:00", "02:00");
    assertFalse(at(week, "17:59"));
    assertTrue(at(week, "18:00"));
    assertTrue(at(week, "23:59"));
    assertTrue(at(week, "00:00"), "yesterday's late hours count just after midnight");
    assertTrue(at(week, "01:59"));
    assertFalse(at(week, "02:00"));
    assertFalse(at(week, "10:00"));
  }

  @Test
  void yesterdaysOvernightHoursCountEvenWhenTodayIsClosed() {
    var week = new ArrayList<>(daily("20:00", "03:00"));
    week.set(4, closed(5)); // Friday closed, Thursday open until 03:00 on Friday
    assertTrue(at(week, "01:00"));
    assertFalse(at(week, "03:00"));
    assertFalse(at(week, "21:00"), "Friday is closed");
  }

  @Test
  void aClosedYesterdayDoesNotOpenTheEarlyHours() {
    var week = new ArrayList<>(daily("20:00", "03:00"));
    week.set(3, closed(4)); // Thursday closed
    assertFalse(at(week, "01:00"));
    assertTrue(at(week, "20:30"), "Friday evening opens as usual");
  }

  @Test
  void dayHoursOfYesterdayDoNotSpillIntoToday() {
    var week = new ArrayList<>(daily("09:00", "17:00"));
    week.set(4, closed(5));
    assertFalse(at(week, "10:00"));
    assertFalse(at(week, "01:00"));
  }

  @Test
  void mondayLooksBackToSunday() {
    var week = new ArrayList<StoreHours>();
    for (int d = 1; d <= 6; d++) week.add(closed(d));
    week.add(open(7, "22:00", "01:00"));
    var monday = LocalDate.of(2026, 12, 7);
    assertEquals(DayOfWeek.MONDAY, monday.getDayOfWeek());
    assertTrue(StoreOpening.openAt(week, monday.atTime(0, 30)));
    assertFalse(StoreOpening.openAt(week, monday.atTime(1, 0)));
  }

  @Test
  void aStoreWithoutHoursIsNeverOpen() {
    assertFalse(StoreOpening.openAt(List.of(), FRIDAY.atTime(12, 0)));
    assertFalse(StoreOpening.openAt(null, FRIDAY.atTime(12, 0)));
    var allClosed = new ArrayList<StoreHours>();
    for (int d = 1; d <= 7; d++) allClosed.add(closed(d));
    assertFalse(StoreOpening.openAt(allClosed, FRIDAY.atTime(12, 0)));
  }

  @Test
  void aMissingWeekdayHasNoHours() {
    var onlyThursday = List.of(open(4, "09:00", "17:00"));
    assertFalse(at(onlyThursday, "12:00"));
  }

  /** Equal times cannot be saved (INVALID_STORE_HOURS, V8 check); a stray row gives no hours rather than all day. */
  @Test
  void equalOpeningAndClosingTimesGiveNoHours() {
    var week = daily("10:00", "10:00");
    for (String time : List.of("00:00", "09:59", "10:00", "10:01", "23:59")) assertFalse(at(week, time), time);
    assertEquals("INVALID_STORE_HOURS", StoreHours.validateWeek(week), "and they are refused on save");
  }

  @Test
  void theClockIsReadOnTheDamascusCalendar() {
    // Thursday 21:30 UTC is Friday 00:30 in Damascus (UTC+3): Thursday's overnight hours are running.
    var week = new ArrayList<>(daily("09:00", "17:00"));
    week.set(3, open(4, "20:00", "01:00"));
    var clock = Clock.fixed(Instant.parse("2026-12-03T21:30:00Z"), ZoneOffset.UTC);
    assertTrue(StoreOpening.openNow(week, clock));
    // Thursday 20:30 UTC is 23:30 in Damascus, still Thursday: open as well.
    assertTrue(StoreOpening.openNow(week, Clock.fixed(Instant.parse("2026-12-03T20:30:00Z"), ZoneOffset.UTC)));
    // Thursday 22:00 UTC is Friday 01:00 in Damascus: Thursday's hours have ended and Friday opens at 09:00.
    assertFalse(StoreOpening.openNow(week, Clock.fixed(Instant.parse("2026-12-03T22:00:00Z"), ZoneOffset.UTC)));
    // Friday 06:00 UTC is 09:00 in Damascus, while UTC still reads 06:00.
    assertTrue(StoreOpening.openNow(week, Clock.fixed(Instant.parse("2026-12-04T06:00:00Z"), ZoneOffset.UTC)));
    assertFalse(StoreOpening.openNow(week, Clock.fixed(Instant.parse("2026-12-04T05:59:00Z"), ZoneOffset.UTC)));
  }
}
