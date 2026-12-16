package com.jovx.api.partners.api;

import java.util.UUID;

/**
 * Published inside the transaction that registers a partner who still has to be activated. Listeners run inside
 * that transaction. {@code createdBy} is the administrator who registered it.
 */
public record PartnerAwaitingActivation(UUID partnerId, String name, UUID createdBy) {}
