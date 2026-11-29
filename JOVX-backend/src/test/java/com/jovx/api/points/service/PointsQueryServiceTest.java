package com.jovx.api.points.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.api.Households;
import com.jovx.api.membership.api.Households.Household;
import com.jovx.api.membership.api.MemberStanding;
import com.jovx.api.points.repository.PointsRepository;
import java.util.*;
import org.junit.jupiter.api.Test;

/** Points belong to the card holder; a family account reads that balance. */
class PointsQueryServiceTest {
  private final PointsRepository repository = mock(PointsRepository.class);
  private final MemberStanding standing = mock(MemberStanding.class);
  private final Households households = mock(Households.class);
  private final PointsQueryService service = new PointsQueryService(repository, standing, households);
  private final UUID holder = UUID.randomUUID();
  private final UUID family = UUID.randomUUID();

  @Test
  void aFamilyAccountReadsTheHoldersBalanceAndFreeze() {
    var household = Optional.of(new Household(holder, List.of(family)));
    when(households.of(holder)).thenReturn(household);
    when(households.of(family)).thenReturn(household);
    when(repository.balance(holder)).thenReturn(75L);
    when(standing.termActive(holder)).thenReturn(true);

    for (UUID reader : List.of(holder, family)) {
      var balance = service.balance(reader);
      assertEquals(75, balance.balance());
      assertFalse(balance.frozen());
    }
    verify(repository, never()).balance(family);

    when(standing.termActive(holder)).thenReturn(false);
    assertTrue(service.balance(family).frozen(), "the holder's term has ended");
  }

  @Test
  void anAccountOutsideAnyHouseholdReadsItsOwnEmptyBalance() {
    when(households.of(family)).thenReturn(Optional.empty());
    var balance = service.balance(family);
    assertEquals(0, balance.balance());
    assertTrue(balance.frozen());
    verify(repository).balance(family);
  }
}
