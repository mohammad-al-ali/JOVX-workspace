package com.jovx.api.ratings.service;

import com.jovx.api.ratings.api.RatingErasure;
import com.jovx.api.ratings.repository.RatingRepository;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * Ratings are deleted rather than blanked: each one carries the rater's name, and the platform keeps nothing of them
 * (default, not yet confirmed by the owner). The partner's average changes accordingly.
 */
@Service
@Profile("local-postgres")
public class RatingErasureService implements RatingErasure {
  private final RatingRepository repository;

  public RatingErasureService(RatingRepository repository) {
    this.repository = repository;
  }

  @Override
  public void eraseAccount(UUID account) {
    if (!TransactionSynchronizationManager.isActualTransactionActive())
      throw new IllegalStateException("Rating erasure must join the caller's transaction");
    repository.eraseAccount(account);
  }
}
