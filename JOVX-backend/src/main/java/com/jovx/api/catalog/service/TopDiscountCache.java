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
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;

/**
 * The shared-cache entry of the Home "Biggest discounts" candidates, and the one place that knows when
 * it is out of date. Whatever changes a candidate calls {@link #changed()} inside its transaction: a
 * product's review, price, stock reaching or leaving zero, show/hide switch, images or deletion, and a
 * category's name. Store and partner changes arrive as {@link PartnerListingChanged}. The entry is
 * dropped only after the commit, so nobody can cache the old data again in between; a rollback leaves it.
 *
 * <p>Changes made directly in the database are not seen; the entry then lives until its expiry.
 */
@Component
@Profile("local-postgres")
public class TopDiscountCache {
  /** The version changes with the stored shape, so an old server never reads a new server's entry. */
  static final String NAME = "catalog:top-discounts:v1";
  private static final JsonMapper JSON = JsonMapper.builder().build();

  /** One eligible product with everything its Home card shows; images as storage keys, not URLs. */
  public record Candidate(UUID productId, UUID partnerId, UUID categoryId, UUID cityId, String name, UUID storeId,
      String storeName, String categoryName, long priceAmount, long memberPriceAmount, String currency, long points,
      List<String> imageKeys) {}

  /** The candidates of one Syrian calendar day, selected with one minimum percent. */
  public record Candidates(long day, String floorPercent, List<Candidate> items) {}

  private final SharedCache cache;
  private final Duration ttl;

  public TopDiscountCache(SharedCache cache, @Value("${jovx.catalog.top-discounts.cache:1h}") Duration ttl) {
    this.cache = cache;
    this.ttl = ttl;
  }

  /**
   * The stored candidates of that day and minimum percent. An entry of another day, one selected with
   * another minimum (the setting changed) or one that cannot be read is a miss.
   */
  Optional<Candidates> read(long day, String floorPercent) {
    try {
      return cache.get(NAME).map(json -> JSON.readValue(json, Candidates.class))
          .filter(c -> c.day() == day && floorPercent.equals(c.floorPercent()) && c.items() != null);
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

  /**
   * Something the list shows changed in the running transaction: drop the entry once it is committed
   * (once per transaction, however many changes it holds). Outside a transaction it is dropped at once.
   */
  public void changed() {
    if (!TransactionSynchronizationManager.isSynchronizationActive()) {
      cache.invalidate(NAME);
      return;
    }
    // The list belongs to the running transaction (a suspended outer one has its own), so one registration
    // per transaction is enough.
    for (var registered : TransactionSynchronizationManager.getSynchronizations())
      if (registered instanceof DropAfterCommit drop && drop.owner() == this) return;
    TransactionSynchronizationManager.registerSynchronization(new DropAfterCommit());
  }

  /**
   * Note for whoever adds another synchronization: Spring stops at the first afterCommit that throws, so
   * one registered before this and failing would skip the invalidation.
   */
  private final class DropAfterCommit implements TransactionSynchronization {
    TopDiscountCache owner() {
      return TopDiscountCache.this;
    }

    @Override public void afterCommit() {
      cache.invalidate(NAME);
    }
  }

  /**
   * A store or partner was listed, unlisted, renamed, moved or got another minimum discount. The event
   * arrives inside the publisher's transaction, so this waits for its commit like every other change.
   */
  @EventListener
  void partnerListingChanged(PartnerListingChanged event) {
    changed();
  }
}
