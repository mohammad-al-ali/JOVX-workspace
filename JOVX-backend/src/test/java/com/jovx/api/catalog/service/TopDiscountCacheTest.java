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
  final Candidates today = new Candidates(20_787, "5", List.of(new Candidate(UUID.randomUUID(), UUID.randomUUID(),
      UUID.randomUUID(), UUID.randomUUID(), "كنافة", UUID.randomUUID(), "حلويات الشام", "حلويات", 30_000, 24_750,
      "SYP", 600, List.of("products/a.jpg"))));

  @AfterEach
  void noTransactionLeftBehind() {
    if (TransactionSynchronizationManager.isSynchronizationActive()) TransactionSynchronizationManager.clearSynchronization();
  }

  @Test
  void whatIsStoredIsReadBackUnchangedForItsDayOnly() {
    cache.store(cache.generation().getAsLong(), today);
    assertEquals(Optional.of(today), cache.read(20_787, "5"));
    assertEquals(Optional.empty(), cache.read(20_788, "5"), "yesterday's entry is a miss");
    assertEquals(Optional.empty(), cache.read(20_787, "7.5"), "selected with another minimum percent");
  }

  @Test
  void aChangeInsideATransactionDropsTheEntryOnlyAfterTheCommit() {
    cache.store(0, today);
    TransactionSynchronizationManager.initSynchronization();
    cache.changed();
    assertEquals(Optional.of(today), cache.read(20_787, "5"), "not committed yet: dropping now would let the old data be cached again");
    assertEquals(0, shared.invalidations);

    TransactionSynchronizationManager.getSynchronizations().forEach(TransactionSynchronization::afterCommit);
    assertEquals(Optional.empty(), cache.read(20_787, "5"));
    assertEquals(1, shared.invalidations);
  }

  /** A transaction manager without a database: begin, commit and rollback only drive the synchronizations. */
  static final class NoDatabase extends org.springframework.transaction.support.AbstractPlatformTransactionManager {
    @Override protected Object doGetTransaction() { return new Object(); }
    @Override protected void doBegin(Object transaction, org.springframework.transaction.TransactionDefinition definition) { }
    @Override protected void doCommit(org.springframework.transaction.support.DefaultTransactionStatus status) { }
    @Override protected void doRollback(org.springframework.transaction.support.DefaultTransactionStatus status) { }
  }

  @Test
  void aPartnerListingEventPublishedInATransactionWaitsForItsCommitAndIsForgottenOnRollback() {
    try (var context = new org.springframework.context.annotation.AnnotationConfigApplicationContext()) {
      context.getEnvironment().setActiveProfiles("local-postgres");
      context.registerBean(TopDiscountCache.class, () -> cache);
      context.refresh();
      var tx = new org.springframework.transaction.support.TransactionTemplate(new NoDatabase());
      cache.store(0, today);

      tx.executeWithoutResult(status -> {
        context.publishEvent(new PartnerListingChanged());
        context.publishEvent(new PartnerListingChanged());
        cache.changed();
        assertEquals(0, shared.invalidations, "still inside the transaction: nothing is dropped yet");
      });
      assertEquals(1, shared.invalidations, "once after the commit, however many changes it held");
      assertEquals(Optional.empty(), cache.read(20_787, "5"));

      cache.store(cache.generation().getAsLong(), today);
      tx.executeWithoutResult(status -> {
        context.publishEvent(new PartnerListingChanged());
        status.setRollbackOnly();
      });
      assertEquals(1, shared.invalidations, "a rolled-back change drops nothing");
      assertEquals(Optional.of(today), cache.read(20_787, "5"));

      tx.executeWithoutResult(status -> cache.changed());
      assertEquals(2, shared.invalidations, "the next transaction registers again");
    }
  }

  @Test
  void aRolledBackChangeLeavesTheEntry() {
    cache.store(0, today);
    TransactionSynchronizationManager.initSynchronization();
    cache.changed();
    TransactionSynchronizationManager.getSynchronizations()
        .forEach(s -> s.afterCompletion(TransactionSynchronization.STATUS_ROLLED_BACK));
    TransactionSynchronizationManager.clearSynchronization();
    assertEquals(Optional.of(today), cache.read(20_787, "5"));
    assertEquals(0, shared.invalidations);
  }

  @Test
  void aChangeOutsideATransactionAndAPartnerListingChangeDropTheEntryAtOnce() {
    cache.store(0, today);
    cache.changed();
    assertEquals(Optional.empty(), cache.read(20_787, "5"));

    cache.store(cache.generation().getAsLong(), today);
    cache.partnerListingChanged(new PartnerListingChanged());
    assertEquals(Optional.empty(), cache.read(20_787, "5"));
    assertEquals(2, shared.invalidations);
  }

  @Test
  void aWriteThatStartedBeforeAnInvalidationIsDropped() {
    long before = cache.generation().getAsLong();
    cache.changed();
    cache.store(before, today);
    assertEquals(Optional.empty(), cache.read(20_787, "5"));
  }

  @Test
  void anUnreachableCacheIsAMissAndNeverAnError() {
    shared.answers = false;
    assertEquals(Optional.empty(), cache.read(20_787, "5"));
    assertTrue(cache.generation().isEmpty());
    cache.store(0, today);
    assertEquals(0, shared.writes);
  }
}
