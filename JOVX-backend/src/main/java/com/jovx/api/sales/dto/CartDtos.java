package com.jovx.api.sales.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.*;

public final class CartDtos {
  private CartDtos() {}

  public record CartItemRequest(@NotNull @Min(1) @Max(SalesDtos.MAX_QUANTITY_VALUE) Integer quantity) {}

  /**
   * One product in a cart, at today's price. available is false for a product that is no longer offered (hidden,
   * removed, or its store stopped): it keeps its name, has no price and cannot be sold. stock is filled for the
   * seller only.
   */
  public record CartLineView(
      UUID productId, String name, int quantity, long priceAmount, long memberPrice, String currency, long points,
      @Schema(types = {"integer", "null"}, format = "int32") Integer stock, boolean outOfStock, boolean available,
      @Schema(types = {"string", "null"}) String coverImageUrl) {}

  /** The cart of one store; it is removed at expiresAt, a day after the last thing added to it. */
  public record CartStoreView(UUID storeId, String storeName, Instant expiresAt, List<CartLineView> items) {}

  public record CartView(List<CartStoreView> stores) {}
}
