package com.jovx.api.catalog.api;

import java.time.Instant;
import java.util.*;

/** What the point of sale needs from the catalog. The caller owns the transaction. */
public interface ProductSales {
  /**
   * Approved products the partner shows to members, at today's member price (decision 8). The points are what a
   * member earns at the seller's {@code tier}: the caller passes the tier it already read for this request, so the
   * points and the tier recorded on the sale cannot come from two different moments.
   */
  List<SellableProduct> sellableIn(UUID storeId, com.jovx.api.partners.api.PartnerTier tier);

  /**
   * One product as it would sell now, at its partner's tier today, without a lock: for a member's cart. Empty when
   * it does not exist or was deleted; {@code sellable} says whether it is shown.
   */
  Optional<SellableProduct> view(UUID productId);

  /** Locks one product row for the sale. Empty when it does not exist or was deleted. Points as in {@link #sellableIn}. */
  Optional<SellableProduct> lockForSale(UUID productId, com.jovx.api.partners.api.PartnerTier tier);

  /**
   * Lowers tracked stock after {@link #lockForSale}. A sale may go beyond the stock (owner decision 2026-12-21): the
   * stock then stops at zero and never goes below it; the caller reports the difference to the seller.
   */
  void takeStock(UUID productId, int quantity, Instant now);

  /**
   * A cancelled sale gives its quantity back to a tracked stock (deleted products are skipped). The stock is capped
   * at the catalog maximum.
   */
  void returnStock(UUID productId, int quantity, Instant now);

  /**
   * memberPrice: custom, or automatic from the partner's minimum discount (decision 65).
   * stock: null when not tracked. sellable: approved and shown (decision 66).
   */
  record SellableProduct(
      UUID id, UUID storeId, UUID partnerId, String name, long priceAmount, long memberPrice, String currency,
      long points, Integer stock, boolean sellable, String coverImageUrl) {
    public boolean outOfStock() {
      return stock != null && stock == 0;
    }
  }
}
