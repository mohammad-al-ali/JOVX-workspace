package com.jovx.api.sales.dto;

import com.jovx.api.sales.model.SalesModels.*;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.*;

public final class SalesDtos {
  private SalesDtos() {}

  // ---- requests ----

  /** code: the member app's QR text (JX2.… online, JX3.… made offline) or the printed card's barcode text. */
  public record ScanRequest(@NotNull UUID storeId, @NotBlank @Size(max = 200) String code) {}

  /**
   * memberPrice and points are for one piece and optional: the seller may give this buyer a lower price or more
   * points than the product offers, never less. Either one needs the free sale permission.
   */
  public record LineRequest(
      @NotNull UUID productId, @NotNull @Min(1) @Max(MAX_QUANTITY_VALUE) Integer quantity,
      @PositiveOrZero Long memberPrice, @PositiveOrZero @Max(MAX_UNIT_POINTS) Long points) {
    public LineRequest(UUID productId, Integer quantity) {
      this(productId, quantity, null, null);
    }

    public boolean changesTerms() {
      return memberPrice != null || points != null;
    }
  }

  /**
   * A service, or a product the store does not list: priced like a free sale, inside an itemised invoice. The
   * discount and the points are the seller's own; left out, they are the partner's agreed ones.
   */
  public record FreeLineRequest(
      @NotBlank @Size(max = 200) String name,
      @NotNull @Positive Long grossAmount,
      @DecimalMin("0") @DecimalMax("100") @Digits(integer = 3, fraction = 2) BigDecimal discountPercent,
      @PositiveOrZero Long points) {}

  /**
   * requestId is created once per invoice screen; a retried submit returns the first sale.
   * PRODUCTS: an itemised invoice with lines, freeLines or both (at most 50 together). FREE: grossAmount (before
   * discount), discountPercent and points; both optional and then the partner's agreed discount and tier points
   * (decisions 6, 10).
   */
  public record SaleRequest(
      @NotNull UUID requestId,
      @NotNull UUID scanId,
      @NotNull SaleKind kind,
      @Size(max = 50) List<@Valid LineRequest> lines,
      @Positive Long grossAmount,
      @DecimalMin("0") @DecimalMax("100") @Digits(integer = 3, fraction = 2) BigDecimal discountPercent,
      @PositiveOrZero Long points,
      @Size(max = 50) List<@Valid FreeLineRequest> freeLines) {
    public SaleRequest(UUID requestId, UUID scanId, SaleKind kind, List<LineRequest> lines, Long grossAmount,
        BigDecimal discountPercent, Long points) {
      this(requestId, scanId, kind, lines, grossAmount, discountPercent, points, null);
    }
  }

  public static final int MAX_QUANTITY_VALUE = 1000;
  /** Keeps points × quantity × lines far inside a long. */
  public static final long MAX_UNIT_POINTS = 1_000_000_000L;

  /** Optional reason the seller gives the member. */
  public record CancelRequest(@Size(max = 300) String reason) {}

  // ---- responses ----

  public record StoreOption(UUID id, String name, boolean active) {}

  /** What the signed-in seller may do; the app shows only these actions. */
  public record Abilities(
      boolean scan, boolean sellProducts, boolean freeSale, boolean readOwnSales, boolean readStoreSales,
      boolean reports) {}

  /**
   * tier: GOLD, SILVER, BRONZE or REGULAR in force today; tierExpiresOn its last day (null when regular);
   * pointsPercent the least percent of the price a member earns on this partner's sales.
   */
  public record SalesContext(
      String partnerName, boolean partnerActive, BigDecimal minimumDiscountPercent, boolean owner,
      List<StoreOption> stores, Abilities can, String tier, java.time.LocalDate tierExpiresOn, int pointsPercent) {}

  public record SellableProductView(
      UUID id, String name, long priceAmount, long memberPrice, String currency, long points, Integer stock,
      boolean outOfStock, String coverImageUrl) {}

  public record MemberView(String name, String memberNumber, String maskedCard) {}

  public record ScanView(
      UUID scanId, UUID storeId, Instant expiresAt, MemberView member, BigDecimal minimumDiscountPercent,
      @Schema(description = "What the buyer asked for from this store (a request list, nothing is reserved). Empty"
          + " when there is none or the seller may not sell products.")
      List<CartDtos.CartLineView> cart) {}

  public record LineView(
      @Schema(types = {"string", "null"}, format = "uuid",
          description = "null for a free line (a service or an unlisted product)")
      UUID productId,
      String name, long unitPrice, long unitMemberPrice, long unitPoints, int quantity, long lineNet, long linePoints) {
    public static LineView of(SaleLine l) {
      return new LineView(l.productId(), l.name(), l.unitPrice(), l.unitMemberPrice(), l.unitPoints(), l.quantity(),
          l.net(), l.points());
    }
  }

  /**
   * A product line of a new sale that asked for more than the tracked stock held (owner decision 2026-12-21: such a
   * sale is allowed). available is the stock just before the sale (0 or more, always below requested); the stock
   * is now 0, never negative.
   */
  public record StockWarning(UUID productId, String name, int requested, int available) {}

  /**
   * Receipt (decision 15): amount, saving and points; lines for a product invoice. member is always the
   * card holder; buyerName is the family account that bought, null when the holder did and empty once that
   * family account has been removed.
   */
  public record SaleView(
      UUID id, Instant createdAt, UUID storeId, String storeName, String partnerName, SaleKind kind, String currency,
      long grossAmount, long discountAmount, long netAmount, BigDecimal discountPercent, long points,
      MemberView member, String sellerName, List<LineView> lines, SaleStatus status, Instant cancelledAt,
      CancellationView cancellation, @Schema(types = {"string", "null"}) String buyerName,
      @Schema(description = "Only POST /partner/sales fills it, in the answer that creates the sale: the product lines"
          + " that asked for more than the tracked stock held (the sale is allowed, the stock stops at 0). Empty when"
          + " every line was covered, always empty on a retried request (the first answer carried it) and on every"
          + " other route.")
      List<StockWarning> stockWarnings) {
    /** The same receipt with the stock warnings of the sale just made. */
    public SaleView withStockWarnings(List<StockWarning> warnings) {
      return new SaleView(id, createdAt, storeId, storeName, partnerName, kind, currency, grossAmount, discountAmount,
          netAmount, discountPercent, points, member, sellerName, lines, status, cancelledAt, cancellation, buyerName,
          List.copyOf(warnings));
    }
  }

  /** The latest cancellation request of a sale; a pending one past its window reads EXPIRED. */
  public record CancellationView(
      UUID id, CancellationStatus status, Instant requestedAt, Instant expiresAt, String reason, Instant decidedAt) {}

  public record TopProductView(UUID productId, String name, long quantity, long net) {}

  /** One Damascus day of a period: its completed sales and what they collected. */
  public record DailySalesView(java.time.LocalDate date, long sales, long netAmount) {}

  /** Decision 39: sales, customers, points and best sellers for a Damascus-time period. */
  public record SalesSummary(
      int days, Instant since, long sales, long customers, long grossAmount, long discountAmount, long netAmount,
      long points, List<TopProductView> topProducts,
      @Schema(description = "One entry per day of the period, oldest first, zeros included (older servers omit it)")
      List<DailySalesView> daily) {}

  /**
   * purchases, totalSavings and totalPoints are lifetime figures over the completed sales, whatever the filters.
   * matching: how many sales (cancelled ones included) the filters keep, before paging; items is one page of them.
   */
  public record MemberPurchases(
      long purchases, long totalSavings, long totalPoints, List<SaleView> items,
      @Schema(description = "How many sales match q/from/to before paging (older servers omit it)") long matching) {}

  /**
   * The Home savings card, over every completed sale since the start (a cancelled sale saves nothing).
   * holder: the reader is the card holder. householdSize: the holder and the family accounts.
   * familySavings: what the whole household saved with the card. personalSavings and purchases: the
   * completed purchases the reader made (a family account: those started by its own QR code; the holder:
   * every other one, the printed card included). items: a family account's own purchases, and for the holder
   * every purchase of the card, each naming a family buyer in buyerName: for the holder purchases is not the
   * length of items. What a family account removed since had bought stays in familySavings only.
   */
  public record MemberSavings(
      boolean holder, int householdSize, long familySavings, long personalSavings, long purchases,
      List<SaleView> items) {}
}
