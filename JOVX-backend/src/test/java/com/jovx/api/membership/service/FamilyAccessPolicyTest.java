package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.api.Households.Household;
import com.jovx.api.membership.model.MembershipModels.FamilyAccount;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import java.time.Instant;
import java.util.*;
import org.junit.jupiter.api.Test;

class FamilyAccessPolicyTest {
  private static final Instant NOW = Instant.parse("2026-11-29T09:00:00Z");
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final FamilyAccountRepository families = mock(FamilyAccountRepository.class);
  private final FamilyAccessPolicy policy = new FamilyAccessPolicy(repository, families);
  private final UUID holder = UUID.randomUUID();
  private final UUID family = UUID.randomUUID();
  private final FamilyAccount row = new FamilyAccount(family, holder, UUID.randomUUID(), NOW, null);

  @Test
  void aFamilyAccountSignsInWhileItBelongsToAHolder() {
    assertTrue(policy.supports("FAMILY_MEMBER"));
    assertFalse(policy.supports("MEMBER"));
    assertFalse(policy.allowed(family, "FAMILY_MEMBER"), "removed, or the holder's membership is deleted");

    when(families.currentHolder(family)).thenReturn(Optional.of(holder));
    assertTrue(policy.allowed(family, "FAMILY_MEMBER"));
    assertFalse(policy.allowed(family, "MEMBER"));
  }

  @Test
  void aFamilyRecordKeepsItsRole() {
    assertTrue(policy.permits(family, "ADMIN"), "an account without a family record is not this policy's concern");
    when(families.find(family)).thenReturn(Optional.of(row));
    assertFalse(policy.permits(family, "ADMIN"));
    assertTrue(policy.permits(family, "FAMILY_MEMBER"));
  }

  @Test
  void theHouseholdIsTheHolderAndTheAccountsThatTakeASlot() {
    when(repository.isMember(holder)).thenReturn(true);
    when(families.currentHolder(family)).thenReturn(Optional.of(holder));
    when(families.current(holder)).thenReturn(List.of(row));

    var expected = Optional.of(new Household(holder, List.of(family)));
    assertEquals(expected, policy.of(holder));
    assertEquals(expected, policy.of(family));
    assertEquals(2, expected.get().size());
    assertEquals(Optional.empty(), policy.of(UUID.randomUUID()));
  }
}
