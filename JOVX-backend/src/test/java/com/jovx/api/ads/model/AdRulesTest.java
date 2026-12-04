package com.jovx.api.ads.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.ads.model.AdModels.*;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;
import org.junit.jupiter.api.Test;

class AdRulesTest {
  static final Instant NOW = Instant.parse("2026-12-04T10:00:00Z");

  static Campaign campaign(int id, int priority, CampaignStatus status, String image, Instant start, Instant end) {
    return new Campaign(new UUID(0, id), UUID.randomUUID(), "t" + id, null, image, DestinationType.NONE, null, start, end,
        priority, status, Set.of(Placement.HOME_TOP), UUID.randomUUID(), start, start);
  }

  static Campaign live(int id, int priority, Instant start) {
    return campaign(id, priority, CampaignStatus.ACTIVE, "ads/x.jpg", start, NOW.plus(Duration.ofDays(10)));
  }

  @Test
  void inForceNeedsActiveAnImageAndNowInsideStartIncludedEndExcluded() {
    var start = NOW.minusSeconds(60);
    var end = NOW.plusSeconds(60);
    assertTrue(AdRules.inForce(campaign(1, 1, CampaignStatus.ACTIVE, "k", start, end), NOW));
    assertTrue(AdRules.inForce(campaign(1, 1, CampaignStatus.ACTIVE, "k", NOW, end), NOW), "start is included");
    assertFalse(AdRules.inForce(campaign(1, 1, CampaignStatus.ACTIVE, "k", start, NOW), NOW), "end is excluded");
    assertFalse(AdRules.inForce(campaign(1, 1, CampaignStatus.ACTIVE, "k", NOW.plusMillis(1), end), NOW));
    assertFalse(AdRules.inForce(campaign(1, 1, CampaignStatus.PAUSED, "k", start, end), NOW));
    assertFalse(AdRules.inForce(campaign(1, 1, CampaignStatus.ARCHIVED, "k", start, end), NOW));
    assertFalse(AdRules.inForce(campaign(1, 1, CampaignStatus.ACTIVE, null, start, end), NOW), "no image yet");
  }

  @Test
  void theWindowMustEndAfterItsStartAndAfterNowAndLastAtMost366Days() {
    assertNull(AdRules.windowError(NOW.minus(Duration.ofDays(3)), NOW.plusSeconds(1), NOW), "a past start is fine");
    assertNull(AdRules.windowError(NOW, NOW.plus(Duration.ofDays(366)), NOW));
    assertEquals("AD_WINDOW_TOO_LONG", AdRules.windowError(NOW, NOW.plus(Duration.ofDays(366)).plusSeconds(1), NOW));
    assertEquals("INVALID_AD_WINDOW", AdRules.windowError(NOW, NOW, NOW));
    assertEquals("INVALID_AD_WINDOW", AdRules.windowError(NOW.plusSeconds(10), NOW, NOW));
    assertEquals("INVALID_AD_WINDOW", AdRules.windowError(null, NOW, NOW));
    assertEquals("INVALID_AD_WINDOW", AdRules.windowError(NOW, null, NOW));
    assertEquals("AD_WINDOW_ENDED", AdRules.windowError(NOW.minus(Duration.ofDays(2)), NOW, NOW));
    var far = NOW.plus(Duration.ofDays(367));
    assertEquals("INVALID_AD_WINDOW", AdRules.windowError(far, far.plus(Duration.ofDays(1)), NOW), "starts too far ahead");
    assertNull(AdRules.windowError(NOW.plus(Duration.ofDays(366)), NOW.plus(Duration.ofDays(367)), NOW));
  }

  @Test
  void higherPriorityComesFirstAndEqualPrioritiesTakeDailyTurns() {
    var a = live(1, 50, NOW.minusSeconds(300));
    var b = live(2, 50, NOW.minusSeconds(200));
    var c = live(3, 50, NOW.minusSeconds(100));
    var top = live(4, 90, NOW.minusSeconds(10));
    var low = live(5, 1, NOW.minusSeconds(999));
    var input = List.of(low, c, top, a, b);
    assertEquals(List.of(top, a, b, c, low), AdRules.order(input, 0, 10));
    assertEquals(List.of(top, b, c, a, low), AdRules.order(input, 1, 10));
    assertEquals(List.of(top, c, a, b, low), AdRules.order(input, 2, 10));
    assertEquals(AdRules.order(input, 0, 10), AdRules.order(input, 3, 10), "the turn comes round every n days");
    assertEquals(AdRules.order(input, 2, 10), AdRules.order(input, -1, 10), "negative day numbers rotate too");
  }

  @Test
  void theSameStartIsOrderedByIdAndTheListIsCapped() {
    var start = NOW.minusSeconds(5);
    var list = new ArrayList<Campaign>();
    for (int i = 9; i >= 1; i--) list.add(live(i, 10, start));
    var ordered = AdRules.order(list, 0, AdRules.MAX_ITEMS);
    assertEquals(5, ordered.size());
    assertEquals(List.of(1, 2, 3, 4, 5), ordered.stream().map(c -> (int) c.id().getLeastSignificantBits()).toList());
    assertEquals(List.of(), AdRules.order(List.of(), 7, 5));
  }

  @Test
  void textIsOneLineWithinItsLimit() {
    assertTrue(AdRules.validLine("عرض اليوم", AdRules.MAX_TITLE));
    assertTrue(AdRules.validLine("x".repeat(80), AdRules.MAX_TITLE));
    assertFalse(AdRules.validLine("x".repeat(81), AdRules.MAX_TITLE));
    assertFalse(AdRules.validLine("", AdRules.MAX_TITLE));
    assertFalse(AdRules.validLine(null, AdRules.MAX_TITLE));
    assertFalse(AdRules.validLine("a\nb", AdRules.MAX_TITLE));
    assertFalse(AdRules.validLine("a\u0000", AdRules.MAX_TITLE));
    assertEquals("x", AdRules.normalized("  x \t"));
    assertNull(AdRules.normalized(null));
  }

  @Test
  void priorityAndStatsRangeBounds() {
    assertTrue(AdRules.validPriority(1));
    assertTrue(AdRules.validPriority(100));
    assertFalse(AdRules.validPriority(0));
    assertFalse(AdRules.validPriority(101));
    var day = LocalDate.of(2026, 12, 4);
    assertTrue(AdRules.validRange(day, day));
    assertTrue(AdRules.validRange(day.minusDays(365), day));
    assertFalse(AdRules.validRange(day.minusDays(366), day));
    assertFalse(AdRules.validRange(day, day.minusDays(1)));
    assertFalse(AdRules.validRange(null, day));
  }

  @Test
  void placementsAndOtherNamesParseExactlyOrNotAtAll() {
    assertEquals(Optional.of(Placement.HOME_TOP), Placement.parse("HOME_TOP"));
    assertEquals(Optional.empty(), Placement.parse("home_top"));
    assertEquals(Optional.empty(), Placement.parse("CITY_TOP"));
    assertEquals(Optional.empty(), Placement.parse(null));
    assertEquals(Optional.of(EventType.CLICK), EventType.parse("CLICK"));
    assertEquals(Optional.empty(), EventType.parse("IMPRESSION"));
    assertEquals(Optional.of(DestinationType.NONE), DestinationType.parse("NONE"));
    assertEquals(Optional.empty(), CampaignStatus.parse("DELETED"));
  }
}
