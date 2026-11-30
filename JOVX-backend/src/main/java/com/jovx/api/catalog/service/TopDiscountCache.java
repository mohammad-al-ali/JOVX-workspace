package com.jovx.api.catalog.service;

import com.jovx.api.common.cache.SharedCache;
import com.jovx.api.partners.api.PartnerListingChanged;
import java.time.Duration;
import java.util.List;
import java.util.Optional;
import java.util.OptionalLong;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;

/**
 * The shared-cache entry of the Home "Biggest discounts" candidates, and the one place that knows when
 * it is out of date. Whatever changes a candidate calls {@link #changed()} inside its transaction: a
 * product's review, price, stock reaching or leaving zero, show/hide switch, images or deletion, and a
 * category's name. Store and partner changes arrive as {@link PartnerListingChanged}. The entry is
 * dropped only after the commit, so nobody can cache the old data again in between.
 *
 * <p>Changes made directly in the database are not seen; the entry then lives until its expiry.
 */
@Component
@Profile("local-postgres")
public class TopDiscountCache {
  /** The version changes with the stored shape, so an old server never reads a new server's entry. */
  static final String NAME = "catalog:top-discounts:v1";
  private static final JsonMapper JSON = JsonMapper.builder().build();

  /** One eligible product with everything its Home card shows. */
  public record Candidate(UUID productId, UUID partnerId, UUID categoryId, UUID cityId, String name, UUID storeId,
      String storeName, String categoryName, long priceAmount, long memberPriceAmount, String currency, long points,
      List<String> imageUrls) {}

  /** The candidates of one Syrian calendar day. */
  public record Candidates(long day, List<Candidate> items) {}

  private final SharedCache cache;
  private final Duration ttl;

  public TopDiscountCache(SharedCache cache, @Value("${jovx.catalog.top-discounts.cache:1h}") Duration ttl) {
    this.cache = cache;
    this.ttl = ttl;
  }

  /** The stored candidates of that day; an entry of another day or one that cannot be read is a miss. */
  Optional<Candidates> read(long day) {
    try {
      return cache.get(NAME).map(json -> JSON.readValue(json, Candidates.class))
          .filter(c -> c.day() == day && c.items() != null);
    } catch (JacksonException e) {
      return Optional.empty();
    }
  }

  /** Read this before loading from the database; empty means there is no cache to store into. */
  OptionalLong generation() {
    return cache.generation(NAME);
  }

  /** Dropped by the cache when anything was invalidated since {@code generation} was read. */
  void store(long generation, Candidates candidates) {
    cache.putIfGeneration(NAME, generation, JSON.writeValueAsString(candidates), ttl);
  }

  /** Something the list shows changed in the running transaction: drop the entry once it is committed. */
  public void changed() {
    if (!TransactionSynchronizationManager.isSynchronizationActive()) {
      cache.invalidate(NAME);
      return;
    }
    TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
      @Override public void afterCommit() {
        cache.invalidate(NAME);
      }
    });
  }

  /** A store or partner was listed, unlisted, renamed, moved or got another minimum discount. */
  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  void partnerListingChanged(PartnerListingChanged event) {
    cache.invalidate(NAME);
  }
}
