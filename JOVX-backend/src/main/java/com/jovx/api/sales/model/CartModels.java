package com.jovx.api.sales.model;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

public final class CartModels {
  private CartModels() {}

  /** A store's cart lives this long after the last thing added to it (owner decision 2026-12-26). */
  public static final Duration CART_LIFE = Duration.ofDays(1);

  /** name: the product's name when it was added, so a product removed since can still be named. */
  public record CartItem(UUID productId, UUID storeId, String name, int quantity, Instant addedAt, Instant expiresAt) {}
}
