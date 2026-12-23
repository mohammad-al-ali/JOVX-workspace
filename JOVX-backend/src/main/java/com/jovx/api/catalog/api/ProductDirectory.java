package com.jovx.api.catalog.api;

import java.util.Optional;
import java.util.UUID;

/** Read-only product facts for other modules (ad destinations). Never exposes prices or partner internals. */
public interface ProductDirectory {
  /** The product when it exists and is not deleted, whatever its review state. */
  Optional<ProductRef> product(UUID productId);

  /**
   * storeId: the store page that shows it. visibleToMembers: approved, shown by the partner, not sold out (a tracked
   * stock at zero, owner decision 2026-12-21), in an active store of an active partner (the same rule as the public
   * store page).
   */
  record ProductRef(UUID id, UUID storeId, boolean visibleToMembers) {}
}
