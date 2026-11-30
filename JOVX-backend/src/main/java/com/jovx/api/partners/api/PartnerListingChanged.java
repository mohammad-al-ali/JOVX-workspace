package com.jovx.api.partners.api;

/**
 * Published inside the transaction that changes what {@link PartnerLookup#listedStores()} returns: a store
 * or partner became active or stopped being active, a store was renamed or moved, or the partner's minimum
 * discount changed. Listeners run inside that transaction: one that keeps answers derived from the listing must wait for
 * the commit itself before dropping them (and do nothing on a rollback).
 */
public record PartnerListingChanged() {}
