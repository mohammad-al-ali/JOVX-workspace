package com.jovx.api.catalog.dto;

import com.jovx.api.catalog.model.CatalogModels.*;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.*;

public final class CatalogDtos {
  private CatalogDtos() {}

  /**
   * memberPriceAmount null = automatic member price (decision 65). points null = the minimum for the price
   * (owner decision 2026-12-20: the partner types only the price). stock only when stockTracked.
   */
  public record ProductRequest(
      @NotNull UUID categoryId,
      @NotBlank @Size(max = 200) String name,
      @Size(max = 2000) String description,
      @NotNull @Positive @Max(1_000_000_000_000L) Long priceAmount,
      @PositiveOrZero Long memberPriceAmount,
      @io.swagger.v3.oas.annotations.media.Schema(types = {"integer", "null"}, format = "int64", minimum = "0",
          description = "Points the product gives. Omit or null = the minimum for the price; a value below that"
              + " minimum is refused with POINTS_BELOW_MINIMUM.")
      @PositiveOrZero Long points,
      @NotNull Boolean stockTracked,
      @Min(0) @Max(1_000_000) Integer stock) {}

  public record CreateProductRequest(@NotNull UUID requestId, @NotNull ProductRequest product) {}

  /** expectedVersion guards against overwriting a newer edit (PRODUCT_CHANGED_RELOAD). */
  public record UpdateProductRequest(@NotNull Integer expectedVersion, @NotNull ProductRequest product) {}

  /**
   * The product form's preview: the same price, member price and points fields as {@link ProductRequest}, nothing
   * else. memberPriceAmount null = automatic; points null = the minimum for the price.
   */
  public record QuoteRequest(
      @NotNull @Positive @Max(1_000_000_000_000L) Long priceAmount,
      @io.swagger.v3.oas.annotations.media.Schema(types = {"integer", "null"}, format = "int64", minimum = "0",
          description = "A custom member price; omit or null = the automatic one (price less the partner's minimum"
              + " discount). Above the automatic price is refused with MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT.")
      @PositiveOrZero Long memberPriceAmount,
      @io.swagger.v3.oas.annotations.media.Schema(types = {"integer", "null"}, format = "int64", minimum = "0",
          description = "Typed points; omit or null = the minimum for the price; below it POINTS_BELOW_MINIMUM.")
      @PositiveOrZero Long points) {}

  /**
   * What the product would show members: the member price in force, the whole discount percent (rounded down, as in
   * the customer-facing product), the minimum points for the price, the points the
   * product would store, and memberPoints: what a member earns now and the partner's wallet pays per piece (the stored
   * points, or the partner tier's minimum when that is more).
   */
  public record QuoteView(long memberPriceAmount, int discountPercent, long minimumPoints, long points,
      long memberPoints) {}

  public record StockRequest(@Min(0) @Max(1_000_000) Integer stock) {}

  public record PublishedRequest(@NotNull Boolean published) {}

  public record ReasonRequest(@NotBlank @Size(max = 500) String reason) {}

  /** {@code expectedVersion}: the {@code version} of the product as the reviewer read it. */
  public record ProductApprovalRequest(@NotNull Integer expectedVersion) {}

  public record ProductRejectionRequest(@NotBlank @Size(max = 500) String reason, @NotNull Integer expectedVersion) {}

  public record CategoryRequest(@NotBlank @Size(max = 100) String name, @NotNull @Min(0) @Max(1000) Integer sortOrder,
      @NotNull Boolean active) {}

  public record CategoryView(UUID id, String name, int sortOrder, boolean active) {
    public static CategoryView of(Category c) {
      return new CategoryView(c.id(), c.name(), c.sortOrder(), c.active());
    }
  }

  public record ImageView(UUID id, int position, String url) {}

  /** For the partner and the administration: everything about one product. */
  public record ProductView(
      UUID id, UUID storeId, String storeName, UUID categoryId, String categoryName, String name, String description,
      long priceAmount, String currency, boolean customMemberPrice, long memberPriceAmount, long minimumPoints,
      long points, long memberPoints, boolean stockTracked, Integer stock, ReviewStatus reviewStatus,
      String reviewReason, boolean published, boolean visibleToMembers, int version, List<ImageView> images,
      Instant updatedAt) {}

  /**
   * For members and guests: only what is shown in the store. discountPercent is whole, rounded down. outOfStock is
   * kept for older clients and is always false: a product whose tracked stock is zero is never listed (owner
   * decision 2026-12-21).
   * favourite is sent only by GET /member/products: whether the signed-in account marked the product.
   */
  public record PublicProductView(
      UUID id, String name, String description, UUID categoryId, String categoryName, long priceAmount,
      long memberPriceAmount, int discountPercent, String currency, long points, boolean outOfStock,
      List<String> imageUrls, UUID storeId, String storeName, String cityName,
      @io.swagger.v3.oas.annotations.media.Schema(description = "Whether the signed-in account marked the product"
          + " as a favourite. Only GET /member/products sends it; the public routes leave it out.")
      Boolean favourite) {}

  /**
   * One slot of the Home "Biggest discounts" list. Amounts are whole currency units; discountPercent is
   * whole, rounded down; featured marks a featured partner's slot (always false until featured partners exist).
   */
  public record TopDiscountItem(
      UUID productId, String name, UUID storeId, String storeName, UUID categoryId, String categoryName,
      long priceAmount, long memberPriceAmount, String currency, int discountPercent, long points,
      List<String> imageUrls, boolean featured) {}

  /** The list in display order, already ranked: clients show it as it is. */
  public record TopDiscountList(List<TopDiscountItem> items) {}

  /** One page of public search results; total counts every match. */
  public record PublicProductPage(long total, int offset, int limit, List<PublicProductView> items) {}

  /**
   * One partner's section of a category in the Store: at most six of its products of the category,
   * and how many it has in all, so the app can offer "view all" when productCount is more than the products sent.
   * tier is GOLD, SILVER, BRONZE or REGULAR, as in the stores list. storeIds are the partner's stores that have
   * products in this category (the app opens the partner page with them), sorted by id.
   */
  @io.swagger.v3.oas.annotations.media.Schema(requiredProperties = {"partnerId", "partnerName", "tier", "storeIds",
      "productCount", "products"})
  public record PartnerProductSection(
      UUID partnerId, String partnerName, String tier, List<UUID> storeIds, int productCount,
      List<PublicProductView> products) {}

  /**
   * One page of sections: total counts every partner that has a product in the category, offset and limit count
   * sections, and nextOffset is the offset of the next page (null on the last one).
   */
  @io.swagger.v3.oas.annotations.media.Schema(requiredProperties = {"total", "offset", "limit", "sections"})
  public record PartnerSectionPage(
      long total, int offset, int limit,
      @io.swagger.v3.oas.annotations.media.Schema(types = {"integer", "null"}, format = "int32") Integer nextOffset,
      List<PartnerProductSection> sections) {}

  /** Image upload result; the product went back to review. */
  public record ImageUploadResult(ProductView product) {}
}
