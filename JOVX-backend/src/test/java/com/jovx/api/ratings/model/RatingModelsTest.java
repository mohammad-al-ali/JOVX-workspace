package com.jovx.api.ratings.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.ratings.model.RatingModels.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.*;
import org.junit.jupiter.api.Test;

class RatingModelsTest {
  private static final Instant AT = Instant.parse("2026-12-04T09:00:00Z");
  private final UUID reason = UUID.randomUUID();

  @Test
  void starsAreOneToFiveAndThreeOrFewerNeedAReason() {
    for (Integer bad : Arrays.asList(null, 0, 6, -1)) assertFalse(RatingModels.validStars(bad), "" + bad);
    for (int ok = 1; ok <= 5; ok++) assertTrue(RatingModels.validStars(ok));
    assertTrue(RatingModels.reasonRequired(1));
    assertTrue(RatingModels.reasonRequired(3));
    assertFalse(RatingModels.reasonRequired(4));
    assertFalse(RatingModels.reasonRequired(5));
  }

  @Test
  void theChangeDecidesWhetherThePartnerHearsAboutIt() {
    var stored = Rating.given(UUID.randomUUID(), UUID.randomUUID(), 2, reason, AT);
    assertEquals(Change.NEW, Change.of(Optional.empty(), 4, null));
    assertEquals(Change.STARS, Change.of(Optional.of(stored), 3, reason));
    assertEquals(Change.REASON_ONLY, Change.of(Optional.of(stored), 2, UUID.randomUUID()));
    assertEquals(Change.NOTHING, Change.of(Optional.of(stored), 2, reason));
    assertTrue(Change.NEW.notifiesPartner(true));
    assertTrue(Change.STARS.notifiesPartner(true));
    assertFalse(Change.REASON_ONLY.notifiesPartner(true), "owner decision: not for a changed reason");
    assertFalse(Change.NOTHING.notifiesPartner(true));
    assertFalse(Change.STARS.notifiesPartner(false), "default: not while hidden");
  }

  @Test
  void anEditKeepsAHiddenRatingHiddenAndHidingKeepsTheMembersDate() {
    var stored = Rating.given(UUID.randomUUID(), UUID.randomUUID(), 5, null, AT);
    var admin = UUID.randomUUID();
    var hidden = stored.hide("مسيء", admin, AT.plusSeconds(60));
    assertFalse(hidden.visible());
    assertEquals(AT, hidden.updatedAt());
    var edited = hidden.edited(1, reason, AT.plusSeconds(120));
    assertFalse(edited.visible());
    assertEquals("مسيء", edited.hiddenReason());
    assertEquals(AT.plusSeconds(120), edited.updatedAt());
    var restored = edited.restore();
    assertTrue(restored.visible());
    assertNull(restored.hiddenReason());
    assertNull(restored.hiddenBy());
    assertNull(restored.hiddenAt());
    assertThrows(IllegalStateException.class, restored::restore);
    assertThrows(IllegalStateException.class, () -> hidden.hide("x", admin, AT));
  }

  @Test
  void theAverageHasOneDecimalHalfUpAndIsNullWithoutRatings() {
    assertNull(new Summary(Map.of()).average());
    assertEquals(0, new Summary(Map.of()).count());
    var summary = new Summary(Map.of(5, 2, 4, 1, 3, 1));
    assertEquals(4, summary.count());
    assertEquals(new BigDecimal("4.3"), summary.average(), "17/4 = 4.25 rounds half up");
    assertEquals(0, summary.of(1));
    assertEquals(new BigDecimal("4.3"), new Totals(4, 17).average());
    assertEquals(new BigDecimal("1.0"), new Totals(3, 3).average());
  }

  @Test
  void labelsAndHidingReasonsAreOneTrimmedLine() {
    assertEquals(Optional.of("النظافة"), Texts.label("  النظافة  "));
    assertEquals(Optional.empty(), Texts.label("   "));
    assertEquals(Optional.empty(), Texts.label(null));
    assertEquals(Optional.empty(), Texts.label("a\nb"));
    assertEquals(Optional.empty(), Texts.label("a\u202Eb"));
    assertEquals(Optional.empty(), Texts.label("x".repeat(61)));
    assertTrue(Texts.label("x".repeat(60)).isPresent());
    assertTrue(Texts.hideReason("x".repeat(200)).isPresent());
    assertEquals(Optional.empty(), Texts.hideReason("x".repeat(201)));
  }
}
