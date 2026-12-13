package com.jovx.api.membership.service;

import com.jovx.api.membership.repository.RenewalRequestRepository;
import static org.mockito.Mockito.*;

import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/** Deleting a card holder closes the family accounts before the membership row accepts no more change. */
class MemberErasureFamilyTest {
  private static final Instant NOW = Instant.parse("2026-11-29T09:00:00Z");

  @AfterEach
  void leaveTheTransaction() {
    TransactionSynchronizationManager.setActualTransactionActive(false);
  }

  @Test
  void theFamilyAccountsGoWithTheirHolder() {
    TransactionSynchronizationManager.setActualTransactionActive(true);
    var repository = mock(MembershipRepository.class);
    var families = mock(FamilyAccountService.class);
    UUID holder = UUID.randomUUID();
    UUID admin = UUID.randomUUID();
    when(repository.memberForUpdate(holder)).thenReturn(Optional.of(
        new Member(holder, "JVX-000001", UUID.randomUUID(), NOW.minusSeconds(3600), NOW.plusSeconds(3600))));

    new MemberErasureService(repository, mock(ObjectDeletions.class), families, mock(RenewalRequestRepository.class)).erase(holder, admin, NOW);

    var order = inOrder(repository, families);
    order.verify(repository).memberForUpdate(holder);
    order.verify(families).closeAll(holder, NOW);
    // What staff wrote when removing a family account may name people.
    order.verify(repository).eraseEventReasons(holder);
    order.verify(repository).eraseMember(holder, NOW);
  }
}
