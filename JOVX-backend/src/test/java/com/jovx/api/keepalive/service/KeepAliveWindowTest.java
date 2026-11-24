package com.jovx.api.keepalive.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Instant;
import java.time.LocalTime;
import java.time.ZoneId;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;

class KeepAliveWindowTest {
  private static final KeepAliveWindow DAMASCUS = KeepAliveWindow.parse("Asia/Damascus", "07:00", "01:00").orElseThrow();

  /** Damascus is UTC+3 all year, so 04:00Z is 07:00 local. */
  @ParameterizedTest
  @CsvSource({
      "2026-11-24T03:59:59Z, false", // 06:59:59 local, one second before opening
      "2026-11-24T04:00:00Z, true",  // 07:00:00 local, opening is inclusive
      "2026-11-24T09:30:00Z, true",  // 12:30 local
      "2026-11-24T20:59:59Z, true",  // 23:59:59 local
      "2026-11-24T21:00:00Z, true",  // 00:00 local, the window runs past midnight
      "2026-11-24T21:59:59Z, true",  // 00:59:59 local
      "2026-11-24T22:00:00Z, false", // 01:00:00 local, closing is exclusive
      "2026-11-25T00:30:00Z, false", // 03:30 local, deep in the closed hours
      "2026-07-15T04:00:00Z, true",  // same offset in summer: no daylight-saving shift
      "2026-07-15T03:59:59Z, false"})
  void damascusWindowRunsFromSevenToOneNextMorning(String instant, boolean expected) {
    assertEquals(expected, DAMASCUS.contains(Instant.parse(instant)), instant);
  }

  @Test
  void aWindowThatDoesNotCrossMidnightIsAPlainRange() {
    var office = KeepAliveWindow.parse("UTC", "09:00", "17:00").orElseThrow();
    assertFalse(office.contains(Instant.parse("2026-11-24T08:59:59Z")));
    assertTrue(office.contains(Instant.parse("2026-11-24T09:00:00Z")));
    assertTrue(office.contains(Instant.parse("2026-11-24T16:59:59Z")));
    assertFalse(office.contains(Instant.parse("2026-11-24T17:00:00Z")));
  }

  @Test
  void equalBoundsMeanTheWholeDay() {
    var always = KeepAliveWindow.parse("UTC", "00:00", "00:00").orElseThrow();
    assertTrue(always.contains(Instant.parse("2026-11-24T00:00:00Z")));
    assertTrue(always.contains(Instant.parse("2026-11-24T13:37:00Z")));
    assertTrue(always.contains(Instant.parse("2026-11-24T23:59:59Z")));
  }

  @Test
  void parsesTheDefaults() {
    assertEquals(new KeepAliveWindow(ZoneId.of("Asia/Damascus"), LocalTime.of(7, 0), LocalTime.of(1, 0)), DAMASCUS);
  }

  @ParameterizedTest
  @ValueSource(strings = {"Nowhere/City", "", "   ", "UTC+99"})
  void anUnknownZoneIsRejected(String zone) {
    assertTrue(KeepAliveWindow.parse(zone, "07:00", "01:00").isEmpty(), zone);
  }

  @ParameterizedTest
  @NullSource
  @ValueSource(strings = {"", "7", "25:00", "07:61", "seven", "7am"})
  void aBadTimeIsRejected(String time) {
    assertTrue(KeepAliveWindow.parse("Asia/Damascus", time, "01:00").isEmpty(), String.valueOf(time));
    assertTrue(KeepAliveWindow.parse("Asia/Damascus", "07:00", time).isEmpty(), String.valueOf(time));
  }
}
