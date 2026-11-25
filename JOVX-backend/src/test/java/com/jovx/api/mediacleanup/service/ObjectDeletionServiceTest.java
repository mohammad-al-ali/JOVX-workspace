package com.jovx.api.mediacleanup.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.model.Backoff;
import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import com.jovx.api.mediacleanup.repository.PendingDeletionRepository.Claimed;
import java.time.*;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

class ObjectDeletionServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private final PendingDeletionRepository repository = mock(PendingDeletionRepository.class);
  private final ImageStore images = mock(ImageStore.class);
  private final PlatformTransactionManager transactions = mock(PlatformTransactionManager.class);

  private ObjectDeletionService service(ImageStore store) {
    return new ObjectDeletionService(repository, store, new TransactionTemplate(transactions),
        Clock.fixed(NOW, ZoneOffset.UTC), true);
  }

  private ObjectDeletionService configured() {
    when(images.configured()).thenReturn(true);
    return service(images);
  }

  @Test
  void schedulingBelongsToTheCallersTransaction() {
    var service = configured();
    assertThrows(IllegalStateException.class, () -> service.schedule("key", NOW));
    verifyNoInteractions(repository);
    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      service.schedule("key", NOW);
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    verify(repository).add("key", NOW);
    verify(images, never()).delete(any());
  }

  @Test
  void aRemovedObjectIsForgotten() {
    configured().deleteNow("key");
    var order = inOrder(images, repository);
    order.verify(images).delete("key");
    order.verify(repository).remove("key");
  }

  @Test
  void aFailedRemovalStaysPendingForALaterTry() {
    doThrow(new IllegalStateException("storage down")).when(images).delete("key");
    var service = configured();
    assertDoesNotThrow(() -> service.deleteNow("key"));
    verify(repository).failed("key", 1, NOW.plus(Duration.ofMinutes(2)), NOW);
    verify(repository, never()).remove(any());
  }

  /** The stand-in used without storage settings "deletes" silently; that must not count. */
  @Test
  void withoutStorageSettingsNothingCountsAsRemoved() {
    var service = service(new ImageStore.NotConfigured());
    service.deleteNow("key");
    verify(repository).failed("key", 1, NOW.plus(Duration.ofMinutes(2)), NOW);
    assertEquals(0, service.run());
    verify(repository, never()).claimDue(any(), any(), anyInt());
    verify(repository, never()).remove(any());
  }

  @Test
  void aRunClaimsDueKeysAndCommitsBeforeCallingStorage() {
    when(repository.claimDue(NOW, NOW.plus(ObjectDeletionService.LEASE), ObjectDeletionService.BATCH))
        .thenReturn(List.of(new Claimed("gone", 0), new Claimed("stuck", 3)));
    doThrow(new IllegalStateException("storage down")).when(images).delete("stuck");

    assertEquals(1, configured().run());

    var order = inOrder(repository, transactions, images);
    order.verify(repository).claimDue(any(), any(), anyInt());
    order.verify(transactions).commit(any());
    order.verify(images).delete("gone");
    order.verify(repository).remove("gone");
    order.verify(images).delete("stuck");
    order.verify(repository).failed("stuck", 4, NOW.plus(Duration.ofMinutes(16)), NOW);
  }

  @Test
  void aDatabaseFailureNeverFailsTheCaller() {
    doThrow(new IllegalStateException("database down")).when(repository).remove("key");
    var service = configured();
    assertDoesNotThrow(() -> service.deleteNow("key"));
  }

  @Test
  void theWaitGrowsButNeverStops() {
    assertEquals(Duration.ofMinutes(2), Backoff.after(1));
    assertEquals(Duration.ofMinutes(4), Backoff.after(2));
    assertEquals(Backoff.MAX, Backoff.after(9));
    assertEquals(Backoff.MAX, Backoff.after(Integer.MAX_VALUE));
  }
}
