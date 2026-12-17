package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.repository.MembershipRepository;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;

/** The administration broadcast audience is the broadcast query: holders and their family accounts (2026-12-17). */
class MembershipAudienceTest {
  @Test
  void theBroadcastUsesTheQueryThatAddsFamilyAccountsAndNotTheMembersOnlyOne() {
    var repository = mock(MembershipRepository.class);
    Instant now = Instant.parse("2026-12-17T09:00:00Z");
    var accounts = List.of(UUID.randomUUID(), UUID.randomUUID());
    when(repository.currentBroadcastAccounts(now)).thenReturn(accounts);

    assertEquals(accounts, new MembershipAudience(repository).activeMemberAccounts(now));
    verify(repository, never()).currentMemberAccounts(any());
  }
}
