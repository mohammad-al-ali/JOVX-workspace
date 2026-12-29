package com.jovx.api.accountdeletion.service;

import static com.jovx.api.common.i18n.TestTexts.reading;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.accountdeletion.dto.AccountDeletionDtos.CreateDeletionRequest;
import com.jovx.api.accountdeletion.model.AccountDeletionModels.*;
import com.jovx.api.accountdeletion.repository.AccountDeletionRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.OwnPinVerification;
import java.time.*;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class MemberDeletionServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private final AccountDeletionRepository repository = mock(AccountDeletionRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final OwnPinVerification pins = mock(OwnPinVerification.class);
  private final PlatformTransactionManager transactions = mock(PlatformTransactionManager.class);
  private final AdminNotifier admins = mock(AdminNotifier.class);
  private final MemberDeletionService service = new MemberDeletionService(repository, actors, pins, admins,
      new TransactionTemplate(transactions), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();

  private DeletionRequest pending() {
    return DeletionRequest.pending(UUID.randomUUID(), "DEL-000001", member, Source.APP, NOW.minusSeconds(60));
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  @Test
  void thePinIsVerifiedBeforeAnyTransactionAndThenTheSessionIsChecked() {
    when(repository.nextRefNumber()).thenReturn(7L);
    var view = service.request(member, session, new CreateDeletionRequest("048291", null));

    var order = inOrder(pins, transactions, actors, repository);
    order.verify(pins).verifyOwnPin(member, session, "048291");
    order.verify(transactions).getTransaction(any());
    order.verify(actors).requireRole(member, session, "MEMBER");
    order.verify(repository).insert(any());
    assertEquals("DEL-000007", view.requestRef());
    assertEquals(Status.PENDING, view.status());
    assertEquals(Source.APP, view.source());
    assertNull(view.completedAt());
    assertNull(view.errorCode());
    var stored = ArgumentCaptor.forClass(DeletionRequest.class);
    verify(repository).insert(stored.capture());
    assertEquals(member, stored.getValue().member());
  }

  @Test
  void aNewRequestTellsTheStaffWhoHandleDeletionsAndARepeatTellsNobody() {
    when(repository.nextRefNumber()).thenReturn(7L);
    var view = service.request(member, session, new CreateDeletionRequest("048291", null));
    verify(admins).toHolders(eq("account.deletion.manage"), isNull(), eq(Notifier.ADMIN_DELETION_REQUESTED), any(),
        reading("رقم الطلب DEL-000007"), eq(Map.of("requestId", view.id().toString())), any());

    reset(admins);
    when(repository.open(member)).thenReturn(Optional.of(pending()));
    service.request(member, session, new CreateDeletionRequest("048291", Source.WEB));
    verifyNoInteractions(admins);
  }

  @Test
  void aRefusedPinCreatesAndReadsNothing() {
    doThrow(new IllegalStateException("refused")).when(pins).verifyOwnPin(member, session, "000000");
    assertThrows(IllegalStateException.class,
        () -> service.request(member, session, new CreateDeletionRequest("000000", Source.WEB)));
    verifyNoInteractions(repository, transactions);
  }

  @Test
  void anOpenRequestIsReturnedInsteadOfANewOneAndStillNeedsThePin() {
    var open = pending();
    when(repository.open(member)).thenReturn(Optional.of(open));
    assertEquals(open.id(), service.request(member, session, new CreateDeletionRequest("048291", Source.WEB)).id());
    verify(pins).verifyOwnPin(member, session, "048291");
    verify(repository, never()).insert(any());
    verify(repository, never()).nextRefNumber();
  }

  @Test
  void theStatusIsNullWithoutARequest() {
    assertNull(service.latest(member, session).request());
    verify(actors).requireRole(member, session, "MEMBER");
  }

  @Test
  void onlyAPendingRequestIsCancelled() {
    var open = pending();
    when(repository.lockLatest(member)).thenReturn(Optional.of(open));
    var view = service.cancel(member, session);
    assertEquals(Status.CANCELLED, view.status());
    assertEquals(NOW, view.updatedAt());
    verify(repository).update(open.cancelled(NOW));
  }

  @Test
  void cancellingAgainReturnsTheCancelledRequest() {
    var cancelled = pending().cancelled(NOW);
    when(repository.lockLatest(member)).thenReturn(Optional.of(cancelled));
    assertEquals(cancelled.id(), service.cancel(member, session).id());
    verify(repository, never()).update(any());
  }

  @Test
  void aRequestUnderProcessingOrEndedCannotBeCancelled() {
    var admin = UUID.randomUUID();
    var processing = pending().processing(admin, NOW);
    for (var request : List.of(processing, processing.completed(admin, NOW), pending().failed(admin, "OTHER", NOW))) {
      when(repository.lockLatest(member)).thenReturn(Optional.of(request));
      assertEquals("DELETION_REQUEST_NOT_CANCELLABLE", code(() -> service.cancel(member, session)));
    }
    when(repository.lockLatest(member)).thenReturn(Optional.empty());
    assertEquals("DELETION_REQUEST_NOT_FOUND", code(() -> service.cancel(member, session)));
    verify(repository, never()).update(any());
  }

  @Test
  void thePinNeverAppearsInText() {
    assertFalse(new CreateDeletionRequest("048291", Source.APP).toString().contains("048291"));
  }
}
