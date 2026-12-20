package com.jovx.api.rewards.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.rewards.model.RewardModels.*;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class RewardRulesTest {
  static Product product(Visibility visibility, int stock) {
    return new Product(UUID.randomUUID(), UUID.randomUUID(), "x", null, null, 10, stock, "p", 3, visibility,
        UUID.randomUUID(), Instant.EPOCH, Instant.EPOCH);
  }

  static Reservation reservation(Status status, LocalDate lastDay, Instant reminded) {
    return new Reservation(UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID(), "x", 10, "p",
        lastDay, RewardRules.expiresAt(lastDay), status, Instant.EPOCH, reminded, null, null, null, null, null, null,
        null, null);
  }

  @Test
  void theLastDayIsTheDamascusDayOfTheReservationPlusTheMonths() {
    // 22:30 UTC on the 18th is already the 19th in Damascus (UTC+3).
    assertEquals(LocalDate.parse("2027-03-19"), RewardRules.lastDay(Instant.parse("2026-12-18T22:30:00Z"), 3));
    assertEquals(LocalDate.parse("2027-03-18"), RewardRules.lastDay(Instant.parse("2026-12-18T20:59:59Z"), 3));
    assertEquals(LocalDate.parse("2027-05-18"), RewardRules.lastDay(Instant.parse("2026-12-18T10:00:00Z"), 5));
    assertEquals(LocalDate.parse("2027-02-28"), RewardRules.lastDay(Instant.parse("2026-11-30T10:00:00Z"), 3),
        "a short month ends on its own last day");
  }

  @Test
  void theDeadlineIsTheEndOfTheLastDayInDamascus() {
    var last = LocalDate.parse("2027-03-18");
    var end = RewardRules.expiresAt(last);
    assertEquals(Instant.parse("2027-03-18T21:00:00Z"), end);
    assertFalse(reservation(Status.READY, last, null).pastDeadline(end.minusMillis(1)));
    assertTrue(reservation(Status.READY, last, null).pastDeadline(end));
  }

  @Test
  void onlyPublishedProductsWithAPieceLeftAreShown() {
    assertTrue(RewardRules.shown(product(Visibility.PUBLISHED, 1)));
    assertFalse(RewardRules.shown(product(Visibility.PUBLISHED, 0)));
    assertFalse(RewardRules.shown(product(Visibility.HIDDEN, 5)));
  }

  @Test
  void theReminderIsDueFromThreeDaysBeforeTheLastDayOnceAndNeverAfterTheDeadline() {
    var last = LocalDate.parse("2027-03-18");
    var ready = reservation(Status.READY, last, null);
    assertFalse(RewardRules.reminderDue(ready, Instant.parse("2027-03-14T20:59:00Z")), "two days before is too early:"
        + " it is still the 14th in Damascus");
    assertTrue(RewardRules.reminderDue(ready, Instant.parse("2027-03-14T21:00:00Z")), "the 15th in Damascus");
    assertTrue(RewardRules.reminderDue(ready, Instant.parse("2027-03-17T12:00:00Z")), "a missed day still reminds");
    assertFalse(RewardRules.reminderDue(ready, RewardRules.expiresAt(last)), "past the deadline");
    assertFalse(RewardRules.reminderDue(reservation(Status.READY, last, Instant.parse("2027-03-15T10:00:00Z")),
        Instant.parse("2027-03-16T10:00:00Z")), "once only");
    assertFalse(RewardRules.reminderDue(reservation(Status.DELIVERED, last, null), Instant.parse("2027-03-16T10:00:00Z")));
  }

  @Test
  void textAndNumberLimits() {
    assertTrue(RewardRules.validLine("هدية", 120));
    assertFalse(RewardRules.validLine("", 120));
    assertFalse(RewardRules.validLine("a\nb", 120));
    assertFalse(RewardRules.validLine("x".repeat(121), 120));
    assertTrue(RewardRules.validText("a\nb", 300));
    assertFalse(RewardRules.validText("a\tb", 300));
    assertFalse(RewardRules.validPrice(0));
    assertTrue(RewardRules.validPrice(1));
    assertFalse(RewardRules.validPrice(RewardRules.MAX_POINTS + 1));
    assertTrue(RewardRules.validStock(0));
    assertFalse(RewardRules.validStock(-1));
    assertFalse(RewardRules.validMonths(0));
    assertTrue(RewardRules.validMonths(RewardRules.DEFAULT_MONTHS));
    assertFalse(RewardRules.validMonths(RewardRules.MAX_MONTHS + 1));
    assertEquals("a", RewardRules.normalized("  a "));
    assertNull(RewardRules.normalized(null));
  }

  @Test
  void enumsParseExactNamesOnly() {
    assertEquals(Visibility.HIDDEN, Visibility.parse(" HIDDEN ").orElseThrow());
    assertTrue(Visibility.parse("hidden").isEmpty());
    assertEquals(Status.READY, Status.parse("READY").orElseThrow());
    assertTrue(Status.parse(null).isEmpty());
  }
}
