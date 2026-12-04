package com.jovx.api.ratings.service;

import com.jovx.api.partners.api.PartnerRatingSummaries;
import com.jovx.api.ratings.repository.RatingRepository;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** The rating shown on store cards: the same visible ratings, average and rounding as the partner's ratings page. */
@Service
@Profile("local-postgres")
public class RatingSummaryService implements PartnerRatingSummaries {
  private final RatingRepository repository;

  public RatingSummaryService(RatingRepository repository) {
    this.repository = repository;
  }

  @Override
  public Map<UUID, RatingSummary> summaries(Collection<UUID> partnerIds) {
    if (partnerIds.isEmpty()) return Map.of();
    var result = new HashMap<UUID, RatingSummary>();
    repository.totals(partnerIds).forEach((partner, totals) -> {
      if (totals.count() > 0) result.put(partner, new RatingSummary(totals.average(), totals.count()));
    });
    return result;
  }
}
