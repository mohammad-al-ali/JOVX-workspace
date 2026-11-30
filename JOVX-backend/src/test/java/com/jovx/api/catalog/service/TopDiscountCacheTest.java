package com.jovx.api.catalog.service;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.service.TopDiscountCache.Candidate;
import com.jovx.api.catalog.service.TopDiscountCache.Candidates;
import com.jovx.api.common.cache.InMemorySharedCache;
import com.jovx.api.partners.api.PartnerListingChanged;
import java.time.Duration;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

class TopDiscountCacheTest {
  final InMemorySharedCache shared = new InMemorySharedCache();
  final TopDiscountCache cache = new TopDiscountCache(shared, Duration.ofHours(1));
  final Candidates today = new Candidates(20_787, List.of(new Candidate(UUID.randomUUID(), UUID.randomUUID(),
      UUID.randomUUID(), UUID.randomUUID(), "كنافة", UUID.randomUUID(), "حلويات الشام", "حلويات", 30_000, 24_750,
      "SYP", 600, List.of("https://img.test/a.jpg"))));

  @AfterEach
  void noTransactionLeftBehind() {
    if (TransactionSynchronizationManager.isSynchronizationActive()) TransactionSynchronizationManager.clearSynchronization();
  }

  @Test
  void whatIsStoredIsReadBackUnchangedForItsDayOnly() {
    cache.store(cache.generation().getAsLong(), today);
    assertEquals(Optional.of(today), cache.read(20_787));
    assertEquals(Optional.empty(), cache.read(20_788), "yesterday's entry is a miss");
  }

  @Test
  void aChangeInsideATransactionDropsTheEntryOnlyAfterTheCommit() {
    cache.store(0, today);
    TransactionSynchronizationManager.initSynchronization();
    cache.changed();
    assertEquals(Optional.of(today), cache.read(20_787), "not committed yet: dropping now would let the old data be cached again");
    assertEquals(0, shared.invalidations);

    TransactionSynchronizationManager.getSynchronizations().forEach(TransactionSynchronization::afterCommit);
    assertEquals(Optional.empty(), cache.read(20_787));
    assertEquals(1, shared.invalidations);
  }

  @Test
  void aRolledBackChangeLeavesTheEntry() {
    cache.store(0, today);
    TransactionSynchronizationManager.initSynchronization();
    cache.changed();
    TransactionSynchronizationManager.getSynchronizations()
        .forEach(s -> s.afterCompletion(TransactionSynchronization.STATUS_ROLLED_BACK));
    TransactionSynchronizationManager.clearSynchronization();
    assertEquals(Optional.of(today), cache.read(20_787));
    assertEquals(0, shared.invalidations);
  }

  @Test
  void aChangeOutsideATransactionAndAPartnerListingChangeDropTheEntryAtOnce() {
    cache.store(0, today);
    cache.changed();
    assertEquals(Optional.empty(), cache.read(20_787));

    cache.store(cache.generation().getAsLong(), today);
    cache.partnerListingChanged(new PartnerListingChanged());
    assertEquals(Optional.empty(), cache.read(20_787));
    assertEquals(2, shared.invalidations);
  }

  @Test
  void aWriteThatStartedBeforeAnInvalidationIsDropped() {
    long before = cache.generation().getAsLong();
    cache.changed();
    cache.store(before, today);
    assertEquals(Optional.empty(), cache.read(20_787));
  }

  @Test
  void anUnreachableCacheIsAMissAndNeverAnError() {
    shared.answers = false;
    assertEquals(Optional.empty(), cache.read(20_787));
    assertTrue(cache.generation().isEmpty());
    cache.store(0, today);
    assertEquals(0, shared.writes);
  }
}
