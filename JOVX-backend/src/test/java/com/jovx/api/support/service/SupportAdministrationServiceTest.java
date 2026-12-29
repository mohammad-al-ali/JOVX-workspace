package com.jovx.api.support.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.support.dto.SupportDtos.CustomerType;
import com.jovx.api.support.dto.SupportDtos.ReplyRequest;
import com.jovx.api.support.model.SupportModels.*;
import com.jovx.api.support.repository.SupportRepository;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

class SupportAdministrationServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private static final Instant EARLIER = NOW.minusSeconds(60);
  private final SupportRepository repository = mock(SupportRepository.class);
  private final AdministrationAccess access = mock(AdministrationAccess.class);
  private final AccountDirectory directory = mock(AccountDirectory.class);
  private final MemberRecords members = mock(MemberRecords.class);
  private final ErasedAccounts erased = mock(ErasedAccounts.class);
  private final PartnerLookup partners = mock(PartnerLookup.class);
  private final Notifier notifier = mock(Notifier.class);
  private final PlatformTransactionManager transactions = mock(PlatformTransactionManager.class);
  private final SupportAdministrationService service = new SupportAdministrationService(repository, access, directory,
      members, partners, erased, notifier, new TransactionTemplate(transactions), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID admin = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID member = UUID.randomUUID();
  private final UUID request = UUID.randomUUID();
  private final Ticket open = new Ticket(UUID.randomUUID(), member, "Private subject", Status.WAITING_SUPPORT, EARLIER,
      EARLIER, EARLIER, null);
  private final ReplyRequest answer = new ReplyRequest(request, "Private answer");

  @BeforeEach
  void aMember() {
    when(members.hold(member)).thenReturn(true);
    when(members.memberNumbers(any())).thenReturn(Map.of(member, "JVX-000001"));
    when(directory.summaries(any())).thenReturn(Map.of(member,
        new AccountDirectory.AccountSummary(member, "Member name", "+12025550100", "ACTIVE", NOW)));
  }

  @AfterEach
  void noLeftoverTransaction() {
    assertFalse(TransactionSynchronizationManager.isActualTransactionActive());
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  private void stored(Ticket ticket) {
    when(repository.ticket(ticket.id())).thenReturn(Optional.of(ticket));
    when(repository.lockTicket(ticket.id())).thenReturn(Optional.of(ticket));
  }

  private void nothingWasWritten() {
    verify(repository, never()).insert(any(Message.class));
    verify(repository, never()).update(any());
    verifyNoInteractions(notifier);
  }

  @Test
  void aReplyIsStoredAndNotifiedInOneTransactionWithoutAnyTicketText() {
    stored(open);

    var posted = service.reply(admin, session, open.id(), answer);

    var order = inOrder(access, members, erased, repository, notifier, transactions);
    order.verify(access).require(admin, session, "support.manage");
    order.verify(members).hold(member);
    // The account is locked before the ticket: the member's own commands take them in that order.
    order.verify(erased).erased(member);
    order.verify(repository).lockRequest(request);
    order.verify(repository).messageByRequest(request);
    order.verify(repository).lockTicket(open.id());
    order.verify(repository).insert(any(Message.class));
    order.verify(repository).update(open.answered(SenderType.SUPPORT, NOW));
    order.verify(notifier).notify(member, "SUPPORT_REPLY", "خدمة العملاء", "وصلك رد جديد من خدمة العملاء.",
        Map.of("ticketId", open.id().toString()), NOW);
    order.verify(transactions).commit(any());
    assertEquals(Status.WAITING_MEMBER, posted.ticket().status());
    assertEquals(SenderType.SUPPORT, posted.message().senderType());
    assertEquals("Member name", posted.ticket().memberName());
    assertEquals("JVX-000001", posted.ticket().memberNumber());
    assertEquals("+12025550100", posted.ticket().memberPhone());
    assertFalse(posted.toString().contains("Private"));
    assertFalse(posted.toString().contains("Member name"));
  }

  @Test
  void aFailedNotificationRollsTheReplyBack() {
    stored(open);
    doThrow(new IllegalStateException("database")).when(notifier).notify(any(), any(), any(), any(), any(), any());
    assertThrows(IllegalStateException.class, () -> service.reply(admin, session, open.id(), answer));
    verify(transactions).rollback(any());
    verify(transactions, never()).commit(any());
  }

  @Test
  void aRetriedReplyNotifiesNobodyAgain() {
    stored(open.close(NOW));
    var existing = Message.written(open.id(), request, false, SenderType.SUPPORT, admin, "Private answer", EARLIER);
    when(repository.messageByRequest(request)).thenReturn(Optional.of(existing));

    assertEquals(existing.id(), service.reply(admin, session, open.id(), answer).message().id());

    nothingWasWritten();
  }

  @Test
  void aRequestIdOfAnotherAdministratorOrOfAMemberMessageIsRefused() {
    stored(open);
    for (var earlier : List.of(
        Message.written(open.id(), request, false, SenderType.SUPPORT, UUID.randomUUID(), "Private answer", EARLIER),
        Message.written(open.id(), request, false, SenderType.MEMBER, admin, "Private answer", EARLIER),
        Message.written(UUID.randomUUID(), request, false, SenderType.SUPPORT, admin, "Private answer", EARLIER))) {
      when(repository.messageByRequest(request)).thenReturn(Optional.of(earlier));
      assertEquals("REQUEST_ID_REUSED", code(() -> service.reply(admin, session, open.id(), answer)));
    }
    nothingWasWritten();
  }

  @Test
  void aClosedTicketTakesNoReply() {
    stored(open.close(NOW));
    assertEquals("SUPPORT_TICKET_CLOSED", code(() -> service.reply(admin, session, open.id(), answer)));
    nothingWasWritten();
  }

  @Test
  void aTicketErasedWhileWaitingForTheMemberIsNotWrittenTo() {
    stored(open);
    when(members.hold(member)).thenReturn(false);
    for (org.junit.jupiter.api.function.Executable call : List.<org.junit.jupiter.api.function.Executable>of(
        () -> service.reply(admin, session, open.id(), answer),
        () -> service.markRead(admin, session, open.id(), null),
        () -> service.close(admin, session, open.id()),
        () -> service.reopen(admin, session, open.id())))
      assertEquals("SUPPORT_TICKET_NOT_FOUND", code(call));
    when(members.hold(member)).thenReturn(true);
    when(erased.erased(member)).thenReturn(true);
    assertEquals("SUPPORT_TICKET_NOT_FOUND", code(() -> service.reply(admin, session, open.id(), answer)));
    verify(repository, never()).lockTicket(any());
    // The member was still there when asked for, but the locked row is gone.
    when(erased.erased(member)).thenReturn(false);
    when(repository.lockTicket(open.id())).thenReturn(Optional.empty());
    assertEquals("SUPPORT_TICKET_NOT_FOUND", code(() -> service.reply(admin, session, open.id(), answer)));
    assertEquals("SUPPORT_TICKET_NOT_FOUND", code(() -> service.close(admin, session, open.id())));
    verify(repository, never()).markReadByAdmin(any(), anyLong(), any());
    nothingWasWritten();
  }

  @Test
  void anUnknownTicketIsNotFoundAndNoMemberIsHeld() {
    var unknown = UUID.randomUUID();
    assertEquals("SUPPORT_TICKET_NOT_FOUND", code(() -> service.ticket(admin, session, unknown, null, 50)));
    assertEquals("SUPPORT_TICKET_NOT_FOUND", code(() -> service.reply(admin, session, unknown, answer)));
    verifyNoInteractions(members, notifier);
  }

  @Test
  void readingMarksNothingAndMarkingIsExplicit() {
    stored(open);
    service.ticket(admin, session, open.id(), null, 50);
    verify(repository, never()).markReadByAdmin(any(), anyLong(), any());
    service.markRead(admin, session, open.id(), null);
    var order = inOrder(members, repository);
    order.verify(members).hold(member);
    order.verify(repository).markReadByAdmin(open.id(), Long.MAX_VALUE, NOW);
    var shown = UUID.randomUUID();
    when(repository.position(open.id(), shown)).thenReturn(Optional.of(4L));
    service.markRead(admin, session, open.id(), shown);
    verify(repository).markReadByAdmin(open.id(), 4L, NOW);
    assertEquals("INVALID_REQUEST", code(() -> service.markRead(admin, session, open.id(), UUID.randomUUID())));
    verify(repository, times(2)).markReadByAdmin(any(), anyLong(), any());
    verifyNoInteractions(notifier);
  }

  @Test
  void closingAndReopeningRepeatWithoutEffect() {
    stored(open);
    assertEquals(Status.CLOSED, service.close(admin, session, open.id()).status());
    verify(repository).update(open.close(NOW));
    assertEquals(Status.WAITING_SUPPORT, service.reopen(admin, session, open.id()).status());
    stored(open.close(EARLIER));
    clearInvocations(repository);
    assertEquals(EARLIER, service.close(admin, session, open.id()).closedAt());
    verify(repository, never()).update(any());
  }

  @Test
  void aReopenedTicketWaitsForWhoeverDidNotWriteLast() {
    var closed = open.close(EARLIER);
    stored(closed);
    when(repository.lastSender(open.id())).thenReturn(Optional.of(SenderType.SUPPORT));
    var view = service.reopen(admin, session, open.id());
    assertEquals(Status.WAITING_MEMBER, view.status());
    assertNull(view.closedAt());
    var order = inOrder(members, repository);
    order.verify(members).hold(member);
    order.verify(repository).lockMemberTickets(member);
    order.verify(repository).lockTicket(open.id());
    order.verify(repository).update(closed.reopen(SenderType.SUPPORT, NOW));

    when(repository.lastSender(open.id())).thenReturn(Optional.of(SenderType.MEMBER));
    assertEquals(Status.WAITING_SUPPORT, service.reopen(admin, session, open.id()).status());
  }

  @Test
  void reopeningRespectsTheOpenTicketLimit() {
    stored(open.close(EARLIER));
    when(repository.openTickets(member)).thenReturn(3);
    assertEquals("SUPPORT_TICKET_LIMIT_REACHED", code(() -> service.reopen(admin, session, open.id())));
    nothingWasWritten();
  }

  @Test
  void theListCarriesLiveMemberFactsAndIsFilteredByAKnownStatusOnly() {
    var gone = new Ticket(UUID.randomUUID(), UUID.randomUUID(), "s", Status.CLOSED, EARLIER, EARLIER, EARLIER, EARLIER);
    when(repository.allTickets(null, 100, 0)).thenReturn(List.of(new ListedTicket(open, 2), new ListedTicket(gone, 0)));

    var rows = service.list(admin, session, "", 500, -1);

    assertEquals("Member name", rows.get(0).memberName());
    assertEquals(2, rows.get(0).unreadCount());
    assertEquals(gone.member(), rows.get(1).memberId());
    assertNull(rows.get(1).memberNumber());
    assertNull(rows.get(1).memberName());
    assertNull(rows.get(1).memberPhone());
    assertFalse(rows.toString().contains("Private"));

    service.list(admin, session, "WAITING_MEMBER", 0, 3);
    verify(repository).allTickets(Status.WAITING_MEMBER, 1, 3);
    assertEquals("INVALID_REQUEST", code(() -> service.list(admin, session, "closed", 50, 0)));
    verify(repository, times(2)).allTickets(any(), anyInt(), anyInt());
  }

  @Test
  void aRefusedAdministratorTouchesNothing() {
    doThrow(new IllegalStateException("FORBIDDEN")).when(access).require(admin, session, "support.manage");
    for (org.junit.jupiter.api.function.Executable call : List.<org.junit.jupiter.api.function.Executable>of(
        () -> service.list(admin, session, null, 50, 0),
        () -> service.ticket(admin, session, open.id(), null, 50),
        () -> service.reply(admin, session, open.id(), answer),
        () -> service.markRead(admin, session, open.id(), null),
        () -> service.close(admin, session, open.id()),
        () -> service.reopen(admin, session, open.id())))
      assertThrows(IllegalStateException.class, call);
    verifyNoInteractions(repository, members, notifier, directory);
  }

  @Test
  void aPartnersTicketNamesThePartnerAndIsAnsweredLikeAMembers() {
    UUID owner = UUID.randomUUID();
    var ticket = Ticket.opened(UUID.randomUUID(), owner, "Wallet", EARLIER);
    stored(ticket);
    when(members.memberNumbers(any())).thenReturn(Map.of());
    when(partners.ownedBy(owner)).thenReturn(Optional.of(new PartnerLookup.PartnerRef(UUID.randomUUID(), "ACTIVE",
        "Shop", java.math.BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(directory.summaries(any())).thenReturn(Map.of(owner,
        new AccountDirectory.AccountSummary(owner, "Owner", "+12025550101", "ACTIVE", NOW)));

    var posted = service.reply(admin, session, ticket.id(), answer).ticket();

    assertEquals(CustomerType.PARTNER, posted.customerType());
    assertEquals("Shop", posted.memberName());
    assertEquals("+12025550101", posted.memberPhone());
    assertNull(posted.memberNumber());
    verify(notifier).notify(eq(owner), eq(Notifier.SUPPORT_REPLY), any(), any(), any(), eq(NOW));
  }

  @Test
  void erasureRemovesEverythingInsideTheCallersTransactionOnly() {
    var erasure = new SupportErasureService(repository);
    assertThrows(IllegalStateException.class, () -> erasure.eraseMember(member));
    verifyNoInteractions(repository);
    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      erasure.eraseMember(member);
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    verify(repository).eraseMember(member);
    verifyNoMoreInteractions(repository);
  }

  @Test
  void theDomainRefusesImpossibleTransitions() {
    var closed = open.close(NOW);
    assertThrows(IllegalStateException.class, () -> closed.answered(SenderType.MEMBER, NOW));
    assertThrows(IllegalStateException.class, () -> closed.close(NOW));
    assertThrows(IllegalStateException.class, () -> open.reopen(SenderType.MEMBER, NOW));
  }
}
