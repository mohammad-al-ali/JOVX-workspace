package com.jovx.api.partners.api;

import java.util.Set;
import java.util.UUID;

/**
 * Lets the public stores list find stores by what they sell without {@code partners} depending on {@code catalog}:
 * catalog implements it with the same visibility rules as the public product list.
 */
public interface StoreProductSearch {
  /**
   * Stores that have a visible product (approved, published, not deleted) whose name contains {@code text}, with
   * Arabic normalization (diacritics, tatweel, hamza and ta marbuta forms ignored). Blank text finds nothing.
   * Whether the store is active is the caller's business.
   */
  Set<UUID> storesSelling(String text);
}
