package com.jovx.api.partners.api;

import java.util.UUID;

/**
 * Published inside the transaction in which administration approves or refuses a store's new logo, so the partner owner
 * can be told. Listeners run inside that transaction. {@code reason} is the refusal reason, null when approved.
 */
public record StoreLogoReviewed(UUID ownerAccount, UUID storeId, String storeName, boolean approved, String reason) {}
