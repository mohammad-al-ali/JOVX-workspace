package com.jovx.api.membership.service;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.dto.MembershipDtos.CreateFamilyAccountRequest;
import com.jovx.api.membership.dto.MembershipDtos.FamilyPinRequest;
import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.notifications.api.NotificationErasure;
import com.jovx.api.security.api.*;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class FamilyAccountServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-29T09:00:00Z");
  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final FamilyAccountRepository families = mock(FamilyAccountRepository.class);
  private final FamilyAccounts accounts = mock(FamilyAccounts.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final ActionLimits limits = mock(ActionLimits.class);
  private final NotificationErasure notifications = mock(NotificationErasure.class);
  private final com.jovx.api.ratings.api.RatingErasure ratings = mock(com.jovx.api.ratings.api.RatingErasure.class);
  private final com.jovx.api.catalog.api.ProductFavouriteErasure favourites = mock(com.jovx.api.catalog.api.ProductFavouriteErasure.class);
  private final com.jovx.api.partners.api.PartnerFavouriteErasure partnerFavourites = mock(com.jovx.api.partners.api.PartnerFavouriteErasure.class);
  private final com.jovx.api.membership.api.FamilyPoints familyPoints = mock(com.jovx.api.membership.api.FamilyPoints.class);
  private final FamilyAccountService service = new FamilyAccountService(repository, families, accounts, directory,
      actors, limits, notifications, ratings, favourites, partnerFavourites, familyPoints, new TransactionTemplate(mock(PlatformTransactionManager.class)),
      Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID holder = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID planId = UUID.randomUUID();
  private final UUID requestId = UUID.randomUUID();
  private final UUID created = UUID.randomUUID();
  private final CreateFamilyAccountRequest request =
      new CreateFamilyAccountRequest(requestId, "Sara", "+12025550101", OK_PIN);

  @BeforeEach
  void aHolderWithTwoSlots() {
    member(NOW.plus(Duration.ofDays(10)));
    when(repository.plan(planId)).thenReturn(Optional.of(new Plan(planId, "Family", 1900, "SYP", 12, 2, true)));
    when(accounts.create("Sara", "+12025550101", OK_PIN)).thenReturn(created);
    when(directory.summaries(any())).thenAnswer(i -> {
      var result = new HashMap<UUID, AccountDirectory.AccountSummary>();
      for (UUID id : i.<Collection<UUID>>getArgument(0))
        result.put(id, new AccountDirectory.AccountSummary(id, "Sara", "+12025550101", "ACTIVE", NOW));
      return result;
    });
  }

  private void member(Instant expiresAt) {
    var row = new Member(holder, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), expiresAt);
    when(repository.member(holder)).thenReturn(Optional.of(row));
    when(repository.memberForUpdate(holder)).thenReturn(Optional.of(row));
  }

  private FamilyAccount family(UUID account, Instant removedAt) {
    return new FamilyAccount(account, holder, UUID.randomUUID(), NOW.minusSeconds(60), removedAt);
  }

  private void assertFails(Kind kind, String code, Runnable call) {
    var failure = assertThrows(DomainException.class, call::run);
    assertEquals(code, failure.code());
    assertEquals(kind, failure.kind());
  }

  @Test
  void theHolderCreatesAnAccountThatTakesASlot() {
    var view = service.create(holder, session, request);

    assertEquals(created, view.id());
    assertEquals("Sara", view.name());
    assertEquals("+12025550101", view.phone());
    assertEquals(NOW, view.createdAt());
    assertFalse(view.toString().contains("Sara"));
    assertFalse(request.toString().contains(OK_PIN));
    var order = inOrder(limits, actors, repository, families, accounts);
    order.verify(limits).reserve("family-account:" + holder, 10, Duration.ofHours(24));
    order.verify(actors).requireRole(holder, session, "MEMBER");
    order.verify(repository).memberForUpdate(holder);
    order.verify(accounts).create("Sara", "+12025550101", OK_PIN);
    order.verify(families).insert(new FamilyAccount(created, holder, requestId, NOW, null));
    order.verify(repository).event(holder, holder, "FAMILY_ACCOUNT_ADDED", NOW);
  }

  @Test
  void aRetriedRequestAnswersTheFirstAccountWithoutCreatingAnother() {
    when(families.byRequest(holder, requestId))
        .thenReturn(Optional.of(new FamilyAccount(created, holder, requestId, NOW.minusSeconds(5), null)));
    when(accounts.phoneMatches(created, "+12025550101")).thenReturn(true);

    assertEquals(created, service.create(holder, session, request).id());
    assertFails(Kind.CONFLICT, "REQUEST_ID_REUSED", () -> service.create(holder, session,
        new CreateFamilyAccountRequest(requestId, "Sara", "+12025550102", OK_PIN)));

    verify(accounts, never()).create(anyString(), anyString(), anyString());
    verify(families, never()).insert(any());
  }

  @Test
  void theRequestIdOfARemovedAccountIsNotAnsweredAgain() {
    when(families.byRequest(holder, requestId))
        .thenReturn(Optional.of(new FamilyAccount(created, holder, requestId, NOW.minusSeconds(5), NOW)));
    assertFails(Kind.CONFLICT, "REQUEST_ID_REUSED", () -> service.create(holder, session, request));
    verifyNoInteractions(accounts);
  }

  @Test
  void thePlanSlotsBoundTheAccounts() {
    when(families.current(holder)).thenReturn(List.of(family(UUID.randomUUID(), null), family(UUID.randomUUID(), null)));
    assertFails(Kind.CONFLICT, "FAMILY_SLOTS_FULL", () -> service.create(holder, session, request));

    when(families.current(holder)).thenReturn(List.of(family(UUID.randomUUID(), null)));
    assertEquals(created, service.create(holder, session, request).id());
  }

  @Test
  void aPlanWithoutFamilySlotsAllowsNone() {
    when(repository.plan(planId)).thenReturn(Optional.of(new Plan(planId, "Single", 900, "SYP", 12, 0, true)));
    assertFails(Kind.CONFLICT, "FAMILY_SLOTS_FULL", () -> service.create(holder, session, request));
    verifyNoInteractions(accounts);
  }

  @Test
  void anEndedTermAddsNobody() {
    member(NOW);
    assertFails(Kind.CONFLICT, "MEMBERSHIP_EXPIRED", () -> service.create(holder, session, request));
    verifyNoInteractions(accounts);
  }

  @Test
  void aPhoneInUseIsRefused() {
    when(accounts.create(anyString(), anyString(), anyString())).thenThrow(new FamilyAccounts.PhoneAlreadyRegistered());
    assertFails(Kind.CONFLICT, "PHONE_ALREADY_REGISTERED", () -> service.create(holder, session, request));
    verify(families, never()).insert(any());
  }

  @Test
  void tooManyAdditionsWaitBeforeAnythingIsRead() {
    when(limits.reserve(anyString(), anyInt(), any())).thenReturn(120L);
    var failure = assertThrows(DomainException.class, () -> service.create(holder, session, request));
    assertEquals(Kind.RATE_LIMITED, failure.kind());
    assertEquals(120, failure.retryAfterSeconds());
    verifyNoInteractions(actors, repository, families, accounts);
  }

  @Test
  void anAccountWithoutAMembershipHasNoFamily() {
    when(repository.member(holder)).thenReturn(Optional.empty());
    when(repository.memberForUpdate(holder)).thenReturn(Optional.empty());
    assertFails(Kind.NOT_FOUND, "MEMBER_NOT_FOUND", () -> service.list(holder, session));
    assertFails(Kind.NOT_FOUND, "MEMBER_NOT_FOUND", () -> service.create(holder, session, request));
    assertFails(Kind.NOT_FOUND, "MEMBER_NOT_FOUND", () -> service.remove(holder, session, created));
  }

  @Test
  void theListCountsTheAccountsAgainstThePlan() {
    var first = family(UUID.randomUUID(), null);
    when(families.current(holder)).thenReturn(List.of(first));

    var overview = service.list(holder, session);

    assertEquals(2, overview.slots());
    assertEquals(1, overview.used());
    assertEquals(first.accountId(), overview.accounts().getFirst().id());
    verify(actors).requireRole(holder, session, "MEMBER");
  }

  @Test
  void eachMemberShowsThePointsHisPurchasesGaveTheHolderWithOneQueryForAll() {
    var sara = family(UUID.randomUUID(), null);
    var omar = family(UUID.randomUUID(), null);
    when(families.current(holder)).thenReturn(List.of(sara, omar));
    when(familyPoints.earnedFor(holder, List.of(sara.accountId(), omar.accountId()))).thenReturn(Map.of(sara.accountId(), 65L));

    var accounts = service.list(holder, session).accounts();

    assertEquals(65, accounts.get(0).pointsEarned());
    assertEquals(0, accounts.get(1).pointsEarned(), "no purchases: zero");
    verify(familyPoints, times(1)).earnedFor(any(), any());
  }

  @Test
  void aHolderWithoutFamilyAccountsAsksForNothingBeyondAnEmptyList() {
    when(families.current(holder)).thenReturn(List.of());

    assertEquals(List.of(), service.list(holder, session).accounts());
    verify(familyPoints).earnedFor(holder, List.of());
  }

  @Test
  void aFamilyAccountWithoutPurchasesHasZeroPointsOnItsOwnPage() {
    when(families.find(created)).thenReturn(Optional.of(family(created, null)));
    when(familyPoints.earnedFor(holder, List.of(created))).thenReturn(Map.of());

    assertEquals(0, service.profile(created, session).pointsEarned());
  }

  @Test
  void aNewAccountStartsAtZeroPoints() {
    when(families.current(holder)).thenReturn(List.of());

    assertEquals(0, service.create(holder, session, request).pointsEarned());
  }

  @Test
  void removingClosesTheAccountAndWhatNotificationsKeep() {
    when(families.find(created)).thenReturn(Optional.of(family(created, null)));

    service.remove(holder, session, created);

    var order = inOrder(actors, repository, families, accounts, notifications, ratings, favourites, partnerFavourites);
    order.verify(actors).requireRole(holder, session, "MEMBER");
    order.verify(repository).memberForUpdate(holder);
    order.verify(families).markRemoved(created, NOW);
    order.verify(repository).dropScanTokensShownBy(created);
    order.verify(repository).dropOfflineDevice(created);
    order.verify(accounts).close(created, NOW);
    order.verify(notifications).eraseAccount(created);
    order.verify(ratings).eraseAccount(created);
    order.verify(favourites).eraseAccount(created);
    order.verify(partnerFavourites).eraseAccount(created);
    order.verify(repository).event(holder, holder, "FAMILY_ACCOUNT_REMOVED", NOW);
  }

  @Test
  void removingAgainChangesNothing() {
    when(families.find(created)).thenReturn(Optional.of(family(created, NOW.minusSeconds(1))));
    service.remove(holder, session, created);
    verifyNoInteractions(accounts, notifications);
    verify(families, never()).markRemoved(any(), any());
  }

  @Test
  void anotherHoldersAccountIsUnknown() {
    when(families.find(created)).thenReturn(Optional.of(
        new FamilyAccount(created, UUID.randomUUID(), UUID.randomUUID(), NOW.minusSeconds(60), null)));
    assertFails(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND", () -> service.remove(holder, session, created));
    assertFails(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND", () -> service.remove(holder, session, UUID.randomUUID()));
    verifyNoInteractions(accounts, notifications);
  }

  @Test
  void aFamilyAccountReadsItsOwnPageAndTheHoldersTerm() {
    when(families.find(created)).thenReturn(Optional.of(family(created, null)));
    when(repository.cardOf(holder)).thenReturn(Optional.of(
        new Card(UUID.randomUUID(), "JVXC-SECRET-1234", "batch", CardStatus.ASSIGNED, holder, NOW, NOW, null)));

    when(familyPoints.earnedFor(holder, List.of(created))).thenReturn(Map.of(created, 120L));

    var me = service.profile(created, session);

    assertEquals(120, me.pointsEarned(), "his own purchases' points, never the holder's balance");
    assertEquals(created, me.id());
    assertEquals("Sara", me.name());
    assertEquals("JVX-000001", me.holderMemberNumber());
    assertEquals("Family", me.planName());
    assertEquals(MembershipState.ACTIVE, me.state());
    assertEquals(10, me.daysRemaining());
    assertTrue(me.canShowQr());
    assertFalse(me.toString().contains("Sara"));
    assertFalse(me.toString().contains("+12025550101"));
    verify(actors).requireRole(created, session, "FAMILY_MEMBER");
  }

  @Test
  void theFamilyPageSaysWhenNoQrCodeWouldBeIssued() {
    when(families.find(created)).thenReturn(Optional.of(family(created, null)));
    assertFalse(service.profile(created, session).canShowQr(), "no assigned card");

    when(repository.cardOf(holder)).thenReturn(Optional.of(
        new Card(UUID.randomUUID(), "JVXC-SECRET-1234", "batch", CardStatus.ASSIGNED, holder, NOW, NOW, null)));
    member(NOW);
    var ended = service.profile(created, session);
    assertFalse(ended.canShowQr());
    assertEquals(MembershipState.EXPIRED, ended.state());
    assertEquals(0, ended.daysRemaining());
  }

  @Test
  void aRemovedAccountHasNoPage() {
    when(families.find(created)).thenReturn(Optional.of(family(created, NOW.minusSeconds(1))));
    assertFails(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND", () -> service.profile(created, session));
  }

  @Test
  void theHolderGivesAFamilyAccountANewPin() {
    when(families.find(created)).thenReturn(Optional.of(family(created, null)));

    service.resetPin(holder, session, created, new FamilyPinRequest(OK_PIN_2));

    var order = inOrder(actors, repository, accounts);
    order.verify(actors).requireRole(holder, session, "MEMBER");
    order.verify(repository).memberForUpdate(holder);
    order.verify(accounts).resetPin(created, OK_PIN_2, NOW);
    order.verify(repository).event(holder, holder, "FAMILY_ACCOUNT_PIN_RESET", NOW);
    assertFalse(new FamilyPinRequest(OK_PIN_2).toString().contains(OK_PIN_2));
  }

  @Test
  void aPinIsNotResetForARemovedAccountOrAnotherHolders() {
    var request = new FamilyPinRequest(OK_PIN_2);
    when(families.find(created)).thenReturn(Optional.of(family(created, NOW.minusSeconds(1))));
    assertFails(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND", () -> service.resetPin(holder, session, created, request));
    when(families.find(created)).thenReturn(Optional.of(
        new FamilyAccount(created, UUID.randomUUID(), UUID.randomUUID(), NOW.minusSeconds(60), null)));
    assertFails(Kind.NOT_FOUND, "FAMILY_ACCOUNT_NOT_FOUND", () -> service.resetPin(holder, session, created, request));
    verifyNoInteractions(accounts);
  }

  @Test
  void deletingTheHolderClosesEveryFamilyAccount() {
    var first = family(UUID.randomUUID(), null);
    var second = family(UUID.randomUUID(), null);
    when(families.current(holder)).thenReturn(List.of(first, second));

    service.closeAll(holder, NOW);

    for (var f : List.of(first, second)) {
      verify(families).markRemoved(f.accountId(), NOW);
      verify(accounts).close(f.accountId(), NOW);
      verify(notifications).eraseAccount(f.accountId());
      verify(ratings).eraseAccount(f.accountId());
      verify(favourites).eraseAccount(f.accountId());
      verify(partnerFavourites).eraseAccount(f.accountId());
    }
  }

  /** A weak PIN: answered after authorization, before the holder's row is locked or anything is created. */
  @Test
  void aWeakPinIsRefusedAfterAuthorizationAndBeforeAnythingIsReadOrWritten() {
    var weakCreate = new CreateFamilyAccountRequest(requestId, "Sara", "+12025550101", weakPin());
    var weakReset = new FamilyPinRequest(weakPin());
    assertThrows(WeakPinException.class, () -> service.create(holder, session, weakCreate));
    assertThrows(WeakPinException.class, () -> service.resetPin(holder, session, created, weakReset));
    verify(actors, times(2)).requireRole(holder, session, "MEMBER");
    verify(repository, never()).memberForUpdate(any());
    verify(families, never()).insert(any());
    verify(families, never()).find(any());
    verifyNoInteractions(accounts);

    // Authorization comes first: a caller who may not act gets that answer, not a statement about the PIN.
    doThrow(new IllegalStateException("denied")).when(actors).requireRole(holder, session, "MEMBER");
    assertThrows(IllegalStateException.class, () -> service.create(holder, session, weakCreate));
    assertThrows(IllegalStateException.class, () -> service.resetPin(holder, session, created, weakReset));
  }
}
