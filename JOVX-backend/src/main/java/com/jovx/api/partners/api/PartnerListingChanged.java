package com.jovx.api.partners.api;

/**
 * Published inside the transaction that changes what {@link PartnerLookup#listedStores()} returns: a store
 * or partner became active or stopped being active, a store was renamed or moved, or the partner's minimum
 * discount changed. Modules that keep answers derived from the listing drop them after the commit.
 */
public record PartnerListingChanged() {}
