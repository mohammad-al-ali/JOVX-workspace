package com.jovx.api.catalog.model;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.CatalogModels.*;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class CatalogRulesTest {
  @Test
  void minimumPointsAreTwoPercentRoundedHalfUp() {
    assertEquals(200, Rules.minimumPoints(10_000));
    assertEquals(247, Rules.minimumPoints(12_345)); // 246.9
    assertEquals(1, Rules.minimumPoints(25)); // 0.5 rounds up
    assertEquals(0, Rules.minimumPoints(24)); // 0.48
  }

  @Test
  void memberPriceFollowsThePartnerMinimumDiscount() {
    var ten = new BigDecimal("10.00");
    assertEquals(9_000, Rules.automaticMemberPrice(10_000, ten));
    assertEquals(8_999, Rules.automaticMemberPrice(9_999, ten)); // 8,999.1
    assertEquals(7_866, Rules.automaticMemberPrice(9_999, new BigDecimal("21.33"))); // 7,866.21
    assertTrue(Rules.validCustomMemberPrice(8_000, 10_000, ten));
    assertTrue(Rules.validCustomMemberPrice(9_000, 10_000, ten));
    assertFalse(Rules.validCustomMemberPrice(9_500, 10_000, ten));
    assertFalse(Rules.validCustomMemberPrice(11_000, 10_000, ten));
  }

  @Test
  void onlyDataChangesNeedReviewAndOnlyApprovedPublishedProductsAreShown() {
    var p = new Product(null, null, null, null, java.util.UUID.randomUUID(), "برغر", null, 10_000, "SYP", null, 200,
        true, 5, ReviewStatus.APPROVED, null, true, 1, null, null);
    var same = new ProductDraft(p.categoryId(), "برغر", null, 10_000, null, 200, true, 0);
    assertFalse(Rules.needsReview(p, same), "stock alone");
    assertTrue(Rules.needsReview(p, new ProductDraft(p.categoryId(), "برغر", null, 11_000, null, 220, true, 5)));
    assertTrue(Rules.visibleToMembers(p, true, true));
    assertFalse(Rules.visibleToMembers(p, false, true));
    assertFalse(Rules.visibleToMembers(new Product(null, null, null, null, p.categoryId(), "برغر", null, 10_000, "SYP",
        null, 200, false, null, ReviewStatus.APPROVED, null, false, 1, null, null), true, true));
  }

  private static Product stocked(boolean tracked, Integer stock) {
    return new Product(null, null, null, null, java.util.UUID.randomUUID(), "برغر", null, 10_000, "SYP", null, 200,
        tracked, stock, ReviewStatus.APPROVED, null, true, 1, null, null);
  }

  /** Owner decision 2026-12-21: tracked stock at zero is never shown to customers; no tracking means unlimited. */
  @Test
  void aProductWhoseTrackedStockIsZeroIsNeverShownToMembers() {
    assertFalse(Rules.inStockForMembers(stocked(true, 0)));
    assertFalse(Rules.visibleToMembers(stocked(true, 0), true, true));
    assertFalse(Rules.inStockForMembers(stocked(true, null)), "tracked without a count counts as zero, as the SQL does");
    assertTrue(Rules.inStockForMembers(stocked(true, 1)));
    assertTrue(Rules.visibleToMembers(stocked(true, 1), true, true));
    assertTrue(Rules.inStockForMembers(stocked(false, null)), "unlimited");
    assertTrue(Rules.visibleToMembers(stocked(false, null), true, true));
    assertTrue(Rules.inStockForMembers(stocked(false, 0)), "a stale count is ignored when stock is not tracked");
    assertEquals("NOT (p.stock_tracked AND COALESCE(p.stock,0)=0)", Rules.NOT_SOLD_OUT_SQL, "the SQL twin of the rule");
  }
}
