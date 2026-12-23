package com.jovx.api.accountdeletion.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.*;

import com.jovx.api.accountdeletion.model.AccountDeletionModels.*;
import com.jovx.api.accountdeletion.repository.AccountDeletionRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.membership.api.MembershipErasure;
import com.jovx.api.memberlocation.api.LocationErasure;
import com.jovx.api.notifications.api.NotificationErasure;
import com.jovx.api.points.api.PointsForfeiture;
import com.jovx.api.sales.api.SalesErasure;
import com.jovx.api.security.api.*;
import com.jovx.api.support.api.SupportErasure;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionSystemException;
import org.springframework.transaction.support.TransactionTemplate;

class DeletionAdministrationServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private final AccountDeletionRepository repository = mock(AccountDeletionRepository.class);
  private final AdministrationAccess access = mock(AdministrationAccess.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final MemberAccountErasure accounts = mock(MemberAccountErasure.class);
  private final MembershipErasure membership = mock(MembershipErasure.class);
  private final PointsForfeiture points = mock(PointsForfeiture.class);
  private final NotificationErasure notifications = mock(NotificationErasure.class);
  private final SalesErasure sales = mock(SalesErasure.class);
  private final SupportErasure support = mock(SupportErasure.class);
  private final LocationErasure locations = mock(LocationErasure.class);
  private final com.jovx.api.ratings.api.RatingErasure ratings = mock(com.jovx.api.ratings.api.RatingErasure.class);
  private final com.jovx.api.catalog.api.ProductFavouriteErasure favourites = mock(com.jovx.api.catalog.api.ProductFavouriteErasure.class);
  private final com.jovx.api.partners.api.PartnerFavouriteErasure partnerFavourites = mock(com.jovx.api.partners.api.PartnerFavouriteErasure.class);
  private final com.jovx.api.rewards.api.RewardsErasure rewards = mock(com.jovx.api.rewards.api.RewardsErasure.class);
  private final PlatformTransactionManager transactions = mock(PlatformTransactionManager.class);
  private final DeletionAdministrationService service = new DeletionAdministrationService(repository, access, directory,
      accounts, membership, points, notifications, sales, support,
      locations, ratings, favourites, partnerFavourites, rewards, new TransactionTemplate(transactions),
      Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID admin = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID member = UUID.randomUUID();
  private final DeletionRequest pending =
      DeletionRequest.pending(UUID.randomUUID(), "DEL-000001", member, Source.APP, NOW.minusSeconds(60));
  private final DeletionRequest processing = pending.processing(admin, NOW.minusSeconds(30));

  @BeforeEach
  void aMemberAccount() {
    when(accounts.lockForErasure(member)).thenReturn(true);
    when(membership.erase(member, admin, NOW)).thenReturn(Optional.of("avatars/key.jpg"));
    when(membership.memberNumbers(any())).thenReturn(Map.of(member, "JVX-000001"));
    when(directory.summaries(any())).thenReturn(Map.of(member,
        new AccountDirectory.AccountSummary(member, "Member name", "+12025550100", "ACTIVE", NOW)));
  }

  private void stored(DeletionRequest request) {
    when(repository.find(request.id())).thenReturn(Optional.of(request));
    when(repository.lock(request.id())).thenReturn(Optional.of(request));
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  private void nothingWasErased() {
    verify(accounts, never()).erase(any(), any());
    verify(membership, never()).erase(any(), any(), any());
    verify(membership, never()).discardPicture(any());
    verifyNoInteractions(points, notifications, sales, support, locations);
    verify(repository, never()).update(any());
  }

  @Test
  void completionErasesEveryModuleInOneTransactionAndDeletesThePictureAfterTheCommit() {
    stored(processing);

    var view = service.complete(admin, session, processing.id());

    var order = inOrder(access, membership, accounts, repository, points, notifications, sales, support,
        locations, ratings, favourites, partnerFavourites, rewards, transactions);
    order.verify(access).require(admin, session, "account.deletion.manage");
    order.verify(membership).lockForErasure(member);
    order.verify(accounts).lockForErasure(member);
    order.verify(repository).lock(processing.id());
    order.verify(membership).erase(member, admin, NOW);
    order.verify(accounts).erase(member, NOW);
    order.verify(rewards).eraseMember(member, NOW);
    order.verify(points).forfeitAll(member, processing.id(), NOW);
    order.verify(notifications).eraseAccount(member);
    order.verify(sales).eraseMember(member, NOW);
    order.verify(support).eraseMember(member);
    order.verify(locations).eraseMember(member);
    order.verify(ratings).eraseAccount(member);
    order.verify(favourites).eraseAccount(member);
    order.verify(partnerFavourites).eraseAccount(member);
    order.verify(repository).update(processing.completed(admin, NOW));
    order.verify(transactions).commit(any());
    order.verify(membership).discardPicture("avatars/key.jpg");
    assertEquals(Status.COMPLETED, view.status());
    assertEquals(NOW, view.completedAt());
    assertNull(view.memberId());
    assertNull(view.memberNumber());
    assertNull(view.memberName());
    assertNull(view.memberPhone());
  }

  @Test
  void aFailingModuleRollsEverythingBackAndKeepsThePicture() {
    stored(processing);
    doThrow(new IllegalStateException("database")).when(sales).eraseMember(member, NOW);

    assertThrows(IllegalStateException.class, () -> service.complete(admin, session, processing.id()));

    verify(transactions).rollback(any());
    verify(transactions, never()).commit(any());
    verify(repository, never()).update(any());
    verify(membership, never()).discardPicture(any());
  }

  @Test
  void aFailingSupportErasureLeavesTheRequestProcessing() {
    stored(processing);
    doThrow(new IllegalStateException("database")).when(support).eraseMember(member);

    assertThrows(IllegalStateException.class, () -> service.complete(admin, session, processing.id()));

    verify(transactions).rollback(any());
    verify(repository, never()).update(any());
    verify(membership, never()).discardPicture(any());
  }

  @Test
  void aFailedCommitKeepsThePicture() {
    stored(processing);
    doThrow(new TransactionSystemException("lost")).when(transactions).commit(any());
    assertThrows(TransactionSystemException.class, () -> service.complete(admin, session, processing.id()));
    verify(membership, never()).discardPicture(any());
  }

  @Test
  void completingAgainChangesNothing() {
    stored(processing.completed(admin, NOW));
    assertEquals(Status.COMPLETED, service.complete(admin, session, processing.id()).status());
    verify(membership, never()).lockForErasure(any());
    nothingWasErased();
  }

  @Test
  void aCompletionThatWonWhileWaitingForTheLocksIsReturned() {
    when(repository.find(processing.id())).thenReturn(Optional.of(processing));
    when(repository.lock(processing.id())).thenReturn(Optional.of(processing.completed(admin, NOW)));
    when(accounts.lockForErasure(member)).thenReturn(false);
    assertEquals(Status.COMPLETED, service.complete(admin, session, processing.id()).status());
    nothingWasErased();
  }

  @Test
  void onlyAProcessingRequestIsCompleted() {
    stored(pending);
    assertEquals("DELETION_REQUEST_NOT_PROCESSING", code(() -> service.complete(admin, session, pending.id())));
    for (var ended : List.of(pending.cancelled(NOW), processing.failed(admin, "OTHER", NOW))) {
      stored(ended);
      assertEquals("DELETION_REQUEST_CLOSED", code(() -> service.complete(admin, session, ended.id())));
    }
    assertEquals("DELETION_REQUEST_NOT_FOUND", code(() -> service.complete(admin, session, UUID.randomUUID())));
    nothingWasErased();
  }

  @Test
  void anAccountThatIsNotAMemberIsNeverErased() {
    stored(processing);
    when(accounts.lockForErasure(member)).thenReturn(false);
    assertEquals("DELETION_TARGET_NOT_MEMBER", code(() -> service.complete(admin, session, processing.id())));
    nothingWasErased();
  }

  @Test
  void aRefusedAdministratorTouchesNothing() {
    doThrow(new IllegalStateException("FORBIDDEN")).when(access).require(admin, session, "account.deletion.manage");
    assertThrows(IllegalStateException.class, () -> service.complete(admin, session, processing.id()));
    assertThrows(IllegalStateException.class, () -> service.startProcessing(admin, session, processing.id()));
    assertThrows(IllegalStateException.class, () -> service.fail(admin, session, processing.id(), "OTHER"));
    assertThrows(IllegalStateException.class, () -> service.list(admin, session, null, 50, 0));
    verifyNoInteractions(repository, accounts, membership);
  }

  @Test
  void processingStartsOnceAndOnlyFromPending() {
    stored(pending);
    var view = service.startProcessing(admin, session, pending.id());
    assertEquals(Status.PROCESSING, view.status());
    assertEquals("Member name", view.memberName());
    assertEquals("+12025550100", view.memberPhone());
    assertEquals("JVX-000001", view.memberNumber());
    assertFalse(view.toString().contains("Member name"));
    verify(repository).update(pending.processing(admin, NOW));

    clearInvocations(repository);
    stored(processing);
    assertEquals(Status.PROCESSING, service.startProcessing(admin, session, processing.id()).status());
    verify(repository, never()).update(any());

    for (var ended : List.of(pending.cancelled(NOW), processing.completed(admin, NOW),
        processing.failed(admin, "OTHER", NOW))) {
      stored(ended);
      assertEquals("DELETION_REQUEST_CLOSED", code(() -> service.startProcessing(admin, session, ended.id())));
    }
    assertEquals("DELETION_REQUEST_NOT_FOUND", code(() -> service.startProcessing(admin, session, UUID.randomUUID())));
  }

  @Test
  void anOpenRequestCanFailAndRepeatingTheSameCodeChangesNothing() {
    for (var open : List.of(pending, processing)) {
      stored(open);
      var view = service.fail(admin, session, open.id(), "IDENTITY_NOT_CONFIRMED");
      assertEquals(Status.FAILED, view.status());
      assertEquals("IDENTITY_NOT_CONFIRMED", view.errorCode());
    }
    clearInvocations(repository);
    var failed = processing.failed(admin, "OTHER", NOW);
    stored(failed);
    assertEquals("OTHER", service.fail(admin, session, failed.id(), "OTHER").errorCode());
    assertEquals("DELETION_REQUEST_CLOSED", code(() -> service.fail(admin, session, failed.id(), "ANOTHER")));
    var completed = processing.completed(admin, NOW);
    stored(completed);
    assertEquals("DELETION_REQUEST_CLOSED", code(() -> service.fail(admin, session, completed.id(), "OTHER")));
    verify(repository, never()).update(any());
  }

  @Test
  void theListShowsNoMemberDataOnceTheAccountIsDeleted() {
    var gone = UUID.randomUUID();
    var earlier = DeletionRequest.pending(UUID.randomUUID(), "DEL-000002", gone, Source.APP, NOW).cancelled(NOW);
    var done = DeletionRequest.pending(UUID.randomUUID(), "DEL-000003", gone, Source.APP, NOW)
        .processing(admin, NOW).completed(admin, NOW);
    when(repository.list(null, 100, 0)).thenReturn(List.of(pending, earlier, done));

    var rows = service.list(admin, session, "", 500, -3);

    assertEquals("Member name", rows.get(0).memberName());
    for (var row : rows.subList(1, 3)) {
      assertNull(row.memberId());
      assertNull(row.memberNumber());
      assertNull(row.memberName());
      assertNull(row.memberPhone());
    }
    // A completed request's account is not even looked up.
    verify(directory).summaries(Set.of(member));
  }

  @Test
  void theListIsFilteredByAKnownStatusOnly() {
    service.list(admin, session, "PROCESSING", 0, 5);
    verify(repository).list(Status.PROCESSING, 1, 5);
    assertEquals("INVALID_REQUEST", code(() -> service.list(admin, session, "processing", 50, 0)));
    verify(repository, times(1)).list(any(), anyInt(), anyInt());
  }

  @Test
  void theDomainRefusesImpossibleTransitions() {
    assertThrows(IllegalStateException.class, () -> pending.completed(admin, NOW));
    assertThrows(IllegalStateException.class, () -> processing.cancelled(NOW));
    assertThrows(IllegalStateException.class, () -> pending.failed(admin, "free text", NOW));
    assertThrows(IllegalStateException.class, () -> processing.completed(admin, NOW).failed(admin, "OTHER", NOW));
  }
}
