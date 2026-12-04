package com.jovx.api.partners.api;

import java.math.BigDecimal;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;

/**
 * Lets the public stores list and the Home featured partners show each partner's rating without {@code partners}
 * depending on {@code ratings}: ratings implements it with the same rules as its public summary (hidden ratings left
 * out).
 */
public interface PartnerRatingSummaries {
  /**
   * One read for the whole page. A partner without a visible rating has no entry; whether the partner is active is
   * the caller's business.
   */
  Map<UUID, RatingSummary> summaries(Collection<UUID> partnerIds);

  /** average: stars to one decimal place (half up), never null here; count: visible ratings, at least 1. */
  record RatingSummary(BigDecimal average, int count) {}
}
