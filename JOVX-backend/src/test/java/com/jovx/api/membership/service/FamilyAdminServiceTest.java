package com.jovx.api.membership.service;

import static com.jovx.api.common.i18n.TestTexts.arabic;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.dto.MembershipDtos.RemoveFamilyAccountRequest;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.notifications.api.NotificationErasure;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.security.api.*;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** Staff see and remove a member's family accounts; the closing steps are the holder's own, not a copy. */
class FamilyAdminServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-30T09:00:00Z");
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final FamilyAccountRepository families = mock(FamilyAccountRepository.class);
  private final FamilyAccounts accounts = mock(FamilyAccounts.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final NotificationErasure erasure = mock(NotificationErasure.class);
  private final com.jovx.api.ratings.api.RatingErasure ratings = mock(com.jovx.api.ratings.api.RatingErasure.class);
  private final com.jovx.api.catalog.api.ProductFavouriteErasure favourites = mock(com.jovx.api.catalog.api.ProductFavouriteErasure.class);
  private final com.jovx.api.partners.api.PartnerFavouriteErasure partnerFavourites = mock(com.jovx.api.partners.api.PartnerFavouriteErasure.class);
  private final AdministrationAccess access = mock(AdministrationAccess.class);
  private final Notifier notifier = mock(Notifier.class);
  private final ErasedAccounts erased = mock(ErasedAccounts.class);
  private final TransactionTemplate tx = new TransactionTemplate(mock(PlatformTransactionManager.class));
  private final Clock clock = Clock.fixed(NOW, ZoneOffset.UTC);
  private final FamilyAccountService holderSide = new FamilyAccountService(repository, families, accounts, directory,
      mock(ActorAccess.class), mock(ActionLimits.class), erasure, ratings, favourites, partnerFavourites,
      mock(com.jovx.api.membership.api.FamilyPoints.class), tx, clock);
  private final FamilyAdminService service =
      new FamilyAdminService(repository, holderSide, access, erased, new MembershipNotices(notifier), tx, clock);
  private final UUID staff = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID holder = UUID.randomUUID();
  private final UUID planId = UUID.randomUUID();
  private final UUID sara = UUID.randomUUID();

  @BeforeEach
  void aHolderWithTwoSlots() {
    var row = new Member(holder, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(10)));
    when(repository.member(holder)).thenReturn(Optional.of(row));
    when(repository.memberForUpdate(holder)).thenReturn(Optional.of(row));
    when(repository.plan(planId)).thenReturn(Optional.of(new Plan(planId, "Family", 1900, "SYP", 12, 2, true)));
    when(directory.summaries(any())).thenAnswer(i -> {
      var result = new HashMap<UUID, AccountDirectory.AccountSummary>();
      for (UUID id : i.<Collection<UUID>>getArgument(0))
        result.put(id, new AccountDirectory.AccountSummary(id, "Sara", "+12025550101", "ACTIVE", NOW));
      return result;
    });
  }

  private FamilyAccount family(UUID owner, Instant removedAt) {
    return new FamilyAccount(sara, owner, UUID.randomUUID(), NOW.minusSeconds(60), removedAt);
  }

  private void assertFails(String code, Runnable call) {
    var failure = assertThrows(DomainException.class, call::run);
    assertEquals(code, failure.code());
    assertEquals(Kind.NOT_FOUND, failure.kind());
  }

  @Test
  void staffSeeTheCurrentAccountsAgainstThePlan() {
    when(families.current(holder)).thenReturn(List.of(family(holder, null)));

    var overview = service.list(staff, session, holder);

    assertEquals(2, overview.slots());
    assertEquals(1, overview.used());
    var shown = overview.accounts().getFirst();
    assertEquals(sara, shown.id());
    assertEquals("Sara", shown.name());
    assertEquals("+12025550101", shown.phone());
    var order = inOrder(access, repository);
    order.verify(access).require(staff, session, "member.manage");
    order.verify(repository).member(holder);
    verify(repository, never()).memberForUpdate(any());
  }

  @Test
  void removingIsTheHoldersRemovalRecordedWithTheStaffActorAndToldToTheHolder() {
    when(families.find(sara)).thenReturn(Optional.of(family(holder, null)));

    service.remove(staff, session, holder, sara, "  the phone's owner does not know the holder  ");

    var order = inOrder(access, repository, erased, families, accounts, erasure, ratings, favourites, partnerFavourites, notifier);
    order.verify(access).require(staff, session, "member.manage");
    order.verify(repository).holdMember(holder);
    // The holder's account row, then the membership row, then the family account's own row: the holder's order.
    order.verify(erased).erased(holder);
    order.verify(repository).memberForUpdate(holder);
    order.verify(families).markRemoved(sara, NOW);
    order.verify(repository).dropScanTokensShownBy(sara);
    order.verify(accounts).close(sara, NOW);
    order.verify(erasure).eraseAccount(sara);
    order.verify(ratings).eraseAccount(sara);
    order.verify(favourites).eraseAccount(sara);
    order.verify(partnerFavourites).eraseAccount(sara);
    order.verify(repository).event(holder, staff, "FAMILY_ACCOUNT_REMOVED", "the phone's owner does not know the holder", NOW);
    order.verify(notifier).notify(eq(holder), eq(Notifier.FAMILY_ACCOUNT_REMOVED), any(), any(),
        eq(Map.of()), eq(NOW));
  }

  @Test
  void theHolderIsNotToldTheReasonNorWhoWasRemoved() {
    when(families.find(sara)).thenReturn(Optional.of(family(holder, null)));

    service.remove(staff, session, holder, sara, "private note");

    verify(notifier).notify(any(), any(), argThat(t -> !arabic(t).contains("private note") && !arabic(t).contains("Sara")),
        argThat(b -> !arabic(b).contains("private note") && !arabic(b).contains("Sara") && !arabic(b).contains("+12025550101")), any(), any());
    assertFalse(new RemoveFamilyAccountRequest("private note").toString().contains("private note"));
  }

  @Test
  void aMissingOrBlankReasonIsRecordedAsNone() {
    for (String reason : Arrays.asList(null, "", "   ")) {
      when(families.find(sara)).thenReturn(Optional.of(family(holder, null)));
      service.remove(staff, session, holder, sara, reason);
    }
    verify(repository, times(3)).event(holder, staff, "FAMILY_ACCOUNT_REMOVED", null, NOW);
  }

  @Test
  void removingAgainChangesNothingAndTellsNobody() {
    when(families.find(sara)).thenReturn(Optional.of(family(holder, NOW.minusSeconds(1))));

    service.remove(staff, session, holder, sara, "again");

    verify(families, never()).markRemoved(any(), any());
    verify(repository, never()).event(any(), any(), any(), any(), any());
    verifyNoInteractions(accounts, erasure, notifier);
  }

  @Test
  void anAccountOfAnotherMemberOrAnUnknownOneIsNotFound() {
    when(families.find(sara)).thenReturn(Optional.of(family(UUID.randomUUID(), null)));
    assertFails("FAMILY_ACCOUNT_NOT_FOUND", () -> service.remove(staff, session, holder, sara, null));
    assertFails("FAMILY_ACCOUNT_NOT_FOUND", () -> service.remove(staff, session, holder, UUID.randomUUID(), null));
    verifyNoInteractions(accounts, erasure, notifier);
  }

  @Test
  void anUnknownMemberHasNoFamily() {
    UUID nobody = UUID.randomUUID();
    assertFails("MEMBER_NOT_FOUND", () -> service.list(staff, session, nobody));
    assertFails("MEMBER_NOT_FOUND", () -> service.remove(staff, session, nobody, sara, null));
    verifyNoInteractions(families, accounts, notifier);
  }

  @Test
  void aHolderBeingDeletedIsNoLongerAMember() {
    when(erased.erased(holder)).thenReturn(true);
    assertFails("MEMBER_NOT_FOUND", () -> service.remove(staff, session, holder, sara, null));
    verify(repository, never()).memberForUpdate(any());
    verifyNoInteractions(families, accounts, notifier);
  }

  @Test
  void aRefusedPermissionReadsAndChangesNothing() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(access).require(any(), any(), any());
    assertThrows(DomainException.class, () -> service.list(staff, session, holder));
    assertThrows(DomainException.class, () -> service.remove(staff, session, holder, sara, null));
    verifyNoInteractions(repository, erased, families, accounts, erasure, notifier);
  }
}
