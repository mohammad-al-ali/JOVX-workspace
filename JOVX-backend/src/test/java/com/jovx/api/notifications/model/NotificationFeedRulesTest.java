package com.jovx.api.notifications.model;

import static com.jovx.api.notifications.model.NotificationModels.*;
import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.notifications.api.Notifier;
import java.time.*;
import java.time.temporal.ChronoUnit;
import java.util.*;
import org.junit.jupiter.api.Test;

/** Week bounds, the page cursor, what a kind looks like, quiet hours and the category switches. */
class NotificationFeedRulesTest {
  private static Instant damascus(String local) {
    return LocalDateTime.parse(local).atZone(DAMASCUS).toInstant();
  }

  // ---- weeks ----

  @Test
  void aWeekRunsFromSaturdayMidnightToTheNextInDamascus() {
    var week = Week.of(0, Instant.parse("2026-11-26T09:00:00Z"));
    assertEquals(Instant.parse("2026-11-20T21:00:00Z"), week.start());
    assertEquals(Instant.parse("2026-11-27T21:00:00Z"), week.end());
    // Friday's last microsecond is still this week; Saturday's first instant starts the next.
    assertEquals(week, Week.of(0, week.end().minus(1, ChronoUnit.MICROS)));
    assertEquals(week, Week.of(0, week.start()));
    assertEquals(week.end(), Week.of(0, week.end()).start());
    assertEquals(week.start(), Week.of(0, week.start().minus(1, ChronoUnit.MICROS)).end());
  }

  @Test
  void anOffsetGoesBackWholeWeeksAndContainsOnlyItsOwnInstants() {
    var now = Instant.parse("2026-11-26T09:00:00Z");
    var last = Week.of(1, now);
    assertEquals(Week.of(0, now).start(), last.end());
    assertEquals(Instant.parse("2026-11-13T21:00:00Z"), last.start());
    assertTrue(last.contains(last.start()));
    assertFalse(last.contains(last.end()));
    assertFalse(last.contains(last.start().minus(1, ChronoUnit.MICROS)));
    var oldest = Week.of(Week.MAX_OFFSET, now);
    assertEquals(DayOfWeek.SATURDAY, oldest.start().atZone(DAMASCUS).getDayOfWeek());
    assertTrue(oldest.start().isBefore(oldest.end()));
  }

  @Test
  void aWeekFollowsTheClockChangesTheZoneHad() {
    var now = Instant.parse("2026-11-26T09:00:00Z");
    int offset = (int) ChronoUnit.WEEKS.between(LocalDate.parse("2021-03-20"), LocalDate.parse("2026-11-21"));
    var week = Week.of(offset, now);
    assertEquals(damascus("2021-03-20T00:00"), week.start());
    assertEquals(damascus("2021-03-27T00:00"), week.end());
    assertEquals(Duration.ofHours(7 * 24 - 1), Duration.between(week.start(), week.end()));
  }

  // ---- cursor ----

  @Test
  void theCursorKeepsMicrosecondsThroughItsTextForm() {
    var id = UUID.randomUUID();
    for (String time : List.of("2026-11-26T09:00:00Z", "2026-11-26T09:00:00.123Z", "2026-11-26T09:00:00.000001Z",
        "2026-11-26T09:00:00.999999Z")) {
      var at = Instant.parse(time);
      assertEquals(Optional.of(new Cursor(at, id)), Cursor.parse(at.toString(), id.toString()));
    }
    assertEquals(Instant.parse("2026-11-26T09:00:00.5Z"),
        Cursor.parse("2026-11-26T12:00:00.5+03:00", id.toString().toUpperCase(Locale.ROOT)).orElseThrow().createdAt());
  }

  @Test
  void aHalfOrMalformedCursorIsRefused() {
    String time = "2026-11-26T09:00:00Z", id = UUID.randomUUID().toString();
    assertTrue(Cursor.parse(null, id).isEmpty());
    assertTrue(Cursor.parse(time, null).isEmpty());
    for (String bad : List.of("", "yesterday", "2026-11-26", "2026-11-26T09:00:00", "2026-11-26T09:00:00 00:00",
        "2026-11-26T09:00:00.0000001Z"))
      assertTrue(Cursor.parse(bad, id).isEmpty(), bad);
    for (String bad : List.of("", "1-1-1-1-1", "jovx:" + id, id + "0", "x".repeat(36)))
      assertTrue(Cursor.parse(time, bad).isEmpty(), bad);
  }

  // ---- presentation ----

  @Test
  void eachKindHasItsCategoryDestinationAndPriority() {
    var data = Map.of("ticketId", "t-1", "saleId", "s-1", "cancellationId", "c-1");
    var expected = new LinkedHashMap<String, Presentation>();
    var normal = Priority.NORMAL;
    expected.put(Notifier.MEMBERSHIP_RENEWED, new Presentation(Category.MEMBERSHIP, "membership", "", normal));
    expected.put(Notifier.MEMBERSHIP_EXPIRING, new Presentation(Category.MEMBERSHIP, "membership", "", normal));
    expected.put(Notifier.FAMILY_ACCOUNT_REMOVED, new Presentation(Category.MEMBERSHIP, "membership", "", normal));
    expected.put(Notifier.SUPPORT_REPLY, new Presentation(Category.SUPPORT, "support", "t-1", normal));
    expected.put(Notifier.SALE_RECEIPT, new Presentation(Category.SAVINGS, "savings", "", normal));
    expected.put(Notifier.SALE_CANCEL_REQUESTED,
        new Presentation(Category.ACCOUNT, "savings", "", Priority.HIGH));
    expected.put(Notifier.MEMBER_MESSAGE, new Presentation(Category.GENERAL, "none", "", normal));
    expected.put(Notifier.SALE_CANCEL_RESULT, new Presentation(Category.ACCOUNT, "none", "", normal));
    expected.put(Notifier.LOW_BALANCE, new Presentation(Category.ACCOUNT, "partner_wallet", "", normal));
    expected.put(Notifier.WALLET_REQUEST_RESULT, new Presentation(Category.ACCOUNT, "partner_wallet", "", normal));
    expected.put(Notifier.PRODUCT_REVIEWED, new Presentation(Category.STORE, "none", "", normal));
    expected.put(Notifier.STORE_LOGO_REVIEWED, new Presentation(Category.STORE, "none", "", normal));
    expected.put(Notifier.ADMIN_MESSAGE, new Presentation(Category.GENERAL, "partner_notifications", "", normal));
    expected.put(Notifier.OFFLINE_DEVICE_ENROLLED, new Presentation(Category.ACCOUNT, "none", "", Priority.HIGH));
    expected.put("SOMETHING_NEW", new Presentation(Category.GENERAL, "none", "", normal));
    expected.forEach((kind, shown) -> assertEquals(shown, Presentation.of(kind, data), kind));
    assertEquals("", Presentation.of(Notifier.SUPPORT_REPLY, Map.of()).actionValue());
  }

  @Test
  void everyDeclaredKindIsMappedOnPurpose() throws Exception {
    // A new kind must not silently fall into the unknown case.
    var general = Set.of(Notifier.MEMBER_MESSAGE, Notifier.ADMIN_MESSAGE);
    for (var field : Notifier.class.getFields()) {
      String kind = (String) field.get(null);
      assertEquals(general.contains(kind), Presentation.of(kind, Map.of()).category() == Category.GENERAL, kind);
    }
  }

  // ---- switches ----

  @Test
  void onlySwitchedCategoriesCanBeBlocked() {
    var off = new PushSettings(false, false, false, false, false, false, false, QuietHours.DEFAULT);
    for (Category category : Category.values()) {
      assertTrue(PushSettings.DEFAULT.allows(category), category.name());
      assertEquals(Set.of(Category.MEMBERSHIP, Category.ACCOUNT, Category.GENERAL).contains(category),
          off.allows(category), category.name());
    }
    var savingsOnly = new PushSettings(false, false, false, false, true, false, false, QuietHours.DEFAULT);
    assertTrue(savingsOnly.allows(Category.SAVINGS));
    assertFalse(savingsOnly.allows(Category.SUPPORT));
  }

  // ---- quiet hours ----

  private static QuietHours quiet(String start, String end) {
    return new QuietHours(true, LocalTime.parse(start), LocalTime.parse(end));
  }

  @Test
  void theDefaultIsOffFromTenToEight() {
    assertEquals(new QuietHours(false, LocalTime.of(22, 0), LocalTime.of(8, 0)), QuietHours.DEFAULT);
    assertTrue(QuietHours.DEFAULT.endOfWindow(damascus("2026-11-26T23:00")).isEmpty(), "switched off");
  }

  @Test
  void aWindowLastsAtLeastAMinuteAndAtMostSixteenHours() {
    for (var window : List.of(quiet("22:00", "08:00"), quiet("22:00", "14:00"), quiet("06:00", "22:00"),
        quiet("00:00", "00:01"), quiet("23:59", "00:00")))
      assertTrue(window.acceptableLength(), window.toString());
    for (var window : List.of(quiet("08:00", "08:00"), quiet("22:00", "14:01"), quiet("06:00", "22:01"),
        quiet("08:00", "07:59"), quiet("00:00", "23:59")))
      assertFalse(window.acceptableLength(), window.toString());
    assertTrue(QuietHours.DEFAULT.acceptableLength());
  }

  @Test
  void anOvernightWindowIncludesItsStartAndExcludesItsEnd() {
    var night = quiet("22:00", "08:00");
    var morning = Optional.of(damascus("2026-11-27T08:00"));
    assertEquals(Optional.empty(), night.endOfWindow(damascus("2026-11-26T21:59:59.999999")));
    assertEquals(morning, night.endOfWindow(damascus("2026-11-26T22:00")));
    assertEquals(morning, night.endOfWindow(damascus("2026-11-26T23:59:59.999999")));
    assertEquals(morning, night.endOfWindow(damascus("2026-11-27T00:00")));
    assertEquals(morning, night.endOfWindow(damascus("2026-11-27T07:59:59.999999")));
    assertEquals(Optional.empty(), night.endOfWindow(damascus("2026-11-27T08:00")));
    assertEquals(Optional.empty(), night.endOfWindow(damascus("2026-11-27T14:00")));
    // 22:00 in Damascus is 19:00 UTC: the window is read on the Damascus clock.
    assertEquals(Optional.of(Instant.parse("2026-11-27T05:00:00Z")),
        night.endOfWindow(Instant.parse("2026-11-26T19:00:00Z")));
  }

  @Test
  void aWindowInsideOneDayEndsTheSameDay() {
    var noon = quiet("13:00", "14:30");
    var end = Optional.of(damascus("2026-11-26T14:30"));
    assertEquals(Optional.empty(), noon.endOfWindow(damascus("2026-11-26T12:59")));
    assertEquals(end, noon.endOfWindow(damascus("2026-11-26T13:00")));
    assertEquals(end, noon.endOfWindow(damascus("2026-11-26T14:29:59")));
    assertEquals(Optional.empty(), noon.endOfWindow(damascus("2026-11-26T14:30")));
  }

  @Test
  void aWindowEndingAtMidnightEndsAtTheNextOne() {
    var evening = quiet("20:00", "00:00");
    assertEquals(Optional.of(damascus("2026-11-27T00:00")), evening.endOfWindow(damascus("2026-11-26T20:00")));
    assertEquals(Optional.empty(), evening.endOfWindow(damascus("2026-11-27T00:00")));
  }

  @Test
  void theEndIsAlwaysAhead() {
    var window = quiet("22:00", "00:30");
    // Around the last clock change back, where an hour was repeated.
    for (Instant now = damascus("2021-10-28T20:00"); now.isBefore(damascus("2021-10-30T04:00"));
        now = now.plus(Duration.ofMinutes(10))) {
      var end = window.endOfWindow(now);
      if (end.isPresent()) assertTrue(end.get().isAfter(now), now.toString());
    }
  }
}
