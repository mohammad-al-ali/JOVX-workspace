package com.jovx.api.support.service;

import static com.jovx.api.common.i18n.TestTexts.reading;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.api.SupportReplyReads;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.support.dto.SupportDtos.*;
import com.jovx.api.support.model.SupportModels.*;
import com.jovx.api.support.repository.SupportRepository;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

class MemberSupportServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private static final Instant EARLIER = NOW.minusSeconds(60);
  private final SupportRepository repository = mock(SupportRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final MemberRecords members = mock(MemberRecords.class);
  private final SupportReplyReads replyNotices = mock(SupportReplyReads.class);
  private final AdminNotifier admins = mock(AdminNotifier.class);
  private final MemberSupportService service = new MemberSupportService(repository, actors, members, replyNotices, admins,
      new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  private final UUID request = UUID.randomUUID();
  private final Ticket open = new Ticket(UUID.randomUUID(), member, "Card", Status.WAITING_MEMBER, EARLIER, EARLIER,
      EARLIER, null);

  @BeforeEach
  void aMember() {
    when(members.hold(member)).thenReturn(true);
  }

  private static String code(org.junit.jupiter.api.function.Executable call) {
    return assertThrows(DomainException.class, call).code();
  }

  private void stored(Ticket ticket) {
    when(repository.ticket(ticket.id())).thenReturn(Optional.of(ticket));
    when(repository.lockTicket(ticket.id())).thenReturn(Optional.of(ticket));
  }

  private CreateTicketRequest creation() {
    return new CreateTicketRequest(request, "  Card  ", "first\r\nsecond ");
  }

  private ReplyRequest answer() {
    return new ReplyRequest(request, "thanks");
  }

  private Message written(UUID ticket, boolean opens, SenderType type, UUID sender, String body) {
    return Message.written(ticket, request, opens, type, sender, body, EARLIER);
  }

  private void nothingWasWritten() {
    verify(repository, never()).insert(any(Ticket.class));
    verify(repository, never()).insert(any(Message.class));
    verify(repository, never()).update(any());
  }

  @Test
  void openingATicketTellsSupportTheSubjectOnlyAndAReplayTellsNobody() {
    var posted = service.create(member, session, creation());
    verify(admins).toHolders(eq("support.manage"), isNull(), eq(Notifier.ADMIN_SUPPORT_MESSAGE), any(), reading("Card"),
        eq(Map.of("ticketId", posted.ticket().id().toString())), eq(NOW));

    reset(admins);
    var first = written(open.id(), true, SenderType.MEMBER, member, "first\nsecond");
    when(repository.messageByRequest(request)).thenReturn(Optional.of(first));
    when(repository.ticket(open.id())).thenReturn(Optional.of(open));
    service.create(member, session, new CreateTicketRequest(request, "Card", "first\r\nsecond "));
    verifyNoInteractions(admins);
  }

  @Test
  void openingATicketStoresNormalisedTextUnderTheLocksInOrder() {
    var posted = service.create(member, session, creation());

    var ticket = ArgumentCaptor.forClass(Ticket.class);
    var message = ArgumentCaptor.forClass(Message.class);
    var order = inOrder(members, actors, repository);
    order.verify(members).hold(member);
    order.verify(actors).requireRole(member, session, "MEMBER");
    order.verify(repository).lockMemberTickets(member);
    order.verify(repository).lockRequest(request);
    order.verify(repository).messageByRequest(request);
    order.verify(repository).openTickets(member);
    order.verify(repository).memberMessagesSince(member, NOW.minus(Duration.ofHours(1)));
    order.verify(repository).insert(ticket.capture());
    order.verify(repository).insert(message.capture());
    assertEquals("Card", ticket.getValue().subject());
    assertEquals(Status.WAITING_SUPPORT, ticket.getValue().status());
    assertEquals(member, ticket.getValue().member());
    assertEquals("first\nsecond", message.getValue().body());
    assertTrue(message.getValue().opensTicket());
    assertEquals(SenderType.MEMBER, message.getValue().senderType());
    assertEquals(ticket.getValue().id(), message.getValue().ticketId());
    assertEquals(posted.ticket().id(), ticket.getValue().id());
    assertEquals(NOW, posted.message().createdAt());
    assertNull(posted.message().readByAdminAt());
  }

  @Test
  void aFourthOpenTicketAndTheTwentyFirstMessageOfAnHourAreRefused() {
    when(repository.openTickets(member)).thenReturn(3);
    assertEquals("SUPPORT_TICKET_LIMIT_REACHED", code(() -> service.create(member, session, creation())));
    when(repository.openTickets(member)).thenReturn(2);
    when(repository.memberMessagesSince(any(), any())).thenReturn(20);
    assertEquals("SUPPORT_MESSAGE_LIMIT_REACHED", code(() -> service.create(member, session, creation())));
    stored(open);
    assertEquals("SUPPORT_MESSAGE_LIMIT_REACHED",
        code(() -> service.reply(member, session, open.id(), answer())));
    nothingWasWritten();
    when(repository.memberMessagesSince(any(), any())).thenReturn(19);
    assertNotNull(service.create(member, session, creation()));
  }

  @Test
  void aRetriedCreationReturnsTheSameTicketEvenAtTheLimits() {
    var existing = written(open.id(), true, SenderType.MEMBER, member, "first\nsecond");
    when(repository.messageByRequest(request)).thenReturn(Optional.of(existing));
    when(repository.openTickets(member)).thenReturn(3);
    when(repository.memberMessagesSince(any(), any())).thenReturn(20);
    stored(open);

    var posted = service.create(member, session, creation());

    assertEquals(open.id(), posted.ticket().id());
    assertEquals(existing.id(), posted.message().id());
    nothingWasWritten();
  }

  @Test
  void aRequestIdUsedForSomethingElseIsRefused() {
    stored(open);
    var other = UUID.randomUUID();
    for (var earlier : List.of(
        written(open.id(), false, SenderType.MEMBER, member, "first\nsecond"),
        written(open.id(), true, SenderType.MEMBER, other, "first\nsecond"),
        written(open.id(), true, SenderType.MEMBER, member, "another text"))) {
      when(repository.messageByRequest(request)).thenReturn(Optional.of(earlier));
      assertEquals("REQUEST_ID_REUSED", code(() -> service.create(member, session, creation())));
    }
    // The same text under another subject.
    when(repository.messageByRequest(request))
        .thenReturn(Optional.of(written(open.id(), true, SenderType.MEMBER, member, "first\nsecond")));
    assertEquals("REQUEST_ID_REUSED",
        code(() -> service.create(member, session, new CreateTicketRequest(request, "Other", "first\nsecond"))));
    for (var earlier : List.of(
        written(UUID.randomUUID(), false, SenderType.MEMBER, member, "thanks"),
        written(open.id(), true, SenderType.MEMBER, member, "thanks"),
        written(open.id(), false, SenderType.SUPPORT, member, "thanks"),
        written(open.id(), false, SenderType.MEMBER, other, "thanks"))) {
      when(repository.messageByRequest(request)).thenReturn(Optional.of(earlier));
      assertEquals("REQUEST_ID_REUSED", code(() -> service.reply(member, session, open.id(), answer())));
    }
    nothingWasWritten();
  }

  @Test
  void aReplyMakesTheTicketWaitForSupport() {
    stored(open);

    var posted = service.reply(member, session, open.id(), answer());

    assertEquals(Status.WAITING_SUPPORT, posted.ticket().status());
    assertEquals(NOW, posted.ticket().lastMessageAt());
    assertEquals(NOW, posted.ticket().updatedAt());
    var order = inOrder(members, actors, repository);
    order.verify(members).hold(member);
    order.verify(actors).requireRole(member, session, "MEMBER");
    order.verify(repository).lockMemberTickets(member);
    order.verify(repository).lockRequest(request);
    order.verify(repository).lockTicket(open.id());
    order.verify(repository).insert(any(Message.class));
    order.verify(repository).update(open.answered(SenderType.MEMBER, NOW));
  }

  @Test
  void aClosedTicketTakesNoReplyButARetryOfAnAcceptedOneStillAnswers() {
    var closed = open.close(NOW);
    stored(closed);
    assertEquals("SUPPORT_TICKET_CLOSED", code(() -> service.reply(member, session, closed.id(), answer())));
    var existing = written(closed.id(), false, SenderType.MEMBER, member, "thanks");
    when(repository.messageByRequest(request)).thenReturn(Optional.of(existing));
    var posted = service.reply(member, session, closed.id(), answer());
    assertEquals(existing.id(), posted.message().id());
    assertEquals(Status.CLOSED, posted.ticket().status());
    nothingWasWritten();
  }

  @Test
  void anotherMembersTicketDoesNotExist() {
    var foreign = new Ticket(open.id(), UUID.randomUUID(), "Card", Status.WAITING_MEMBER, EARLIER, EARLIER, EARLIER,
        null);
    stored(foreign);
    for (org.junit.jupiter.api.function.Executable call : List.<org.junit.jupiter.api.function.Executable>of(
        () -> service.ticket(member, session, open.id(), null, 50),
        () -> service.reply(member, session, open.id(), answer()),
        () -> service.markRead(member, session, open.id(), null),
        () -> service.close(member, session, open.id())))
      assertEquals("SUPPORT_TICKET_NOT_FOUND", code(call));
    verify(repository, never()).messagesBefore(any(), any(), anyInt());
    verify(repository, never()).markReadByMember(any(), anyLong(), any());
    verify(repository, never()).lockTicket(any());
    verify(repository, never()).messageByRequest(any());
    verifyNoInteractions(replyNotices);
    nothingWasWritten();
  }

  @Test
  void closingHappensOnceAndMarkingReadIsExplicit() {
    stored(open);
    service.ticket(member, session, open.id(), null, 50);
    verify(repository, never()).markReadByMember(any(), anyLong(), any());

    verifyNoInteractions(replyNotices);

    service.markRead(member, session, open.id(), null);
    verify(repository).markReadByMember(open.id(), Long.MAX_VALUE, NOW);
    verify(replyNotices).markSupportRepliesRead(member, open.id(), null, NOW);
    var shown = UUID.randomUUID();
    when(repository.position(open.id(), shown)).thenReturn(Optional.of(7L));
    when(repository.writtenAt(open.id(), shown)).thenReturn(Optional.of(EARLIER));
    service.markRead(member, session, open.id(), shown);
    verify(repository).markReadByMember(open.id(), 7L, NOW);
    // Replies written after the newest message shown keep their notification unread.
    verify(replyNotices).markSupportRepliesRead(member, open.id(), EARLIER, NOW);
    assertEquals("INVALID_REQUEST",
        code(() -> service.markRead(member, session, open.id(), UUID.randomUUID())));
    verify(repository, times(2)).markReadByMember(any(), anyLong(), any());
    verifyNoMoreInteractions(replyNotices);

    var view = service.close(member, session, open.id());
    assertEquals(Status.CLOSED, view.status());
    assertEquals(NOW, view.closedAt());
    assertEquals(EARLIER, view.lastMessageAt());
    verify(repository).update(open.close(NOW));

    clearInvocations(repository);
    stored(open.close(EARLIER));
    assertEquals(EARLIER, service.close(member, session, open.id()).closedAt());
    verify(repository, never()).update(any());
  }

  @Test
  void messagesArePagedOldestFirstFromTheLatest() {
    stored(open);
    var newest = written(open.id(), false, SenderType.SUPPORT, UUID.randomUUID(), "three");
    var middle = written(open.id(), false, SenderType.MEMBER, member, "two");
    var oldest = written(open.id(), true, SenderType.MEMBER, member, "one");
    when(repository.messagesBefore(open.id(), null, 3)).thenReturn(List.of(newest, middle, oldest));

    var detail = service.ticket(member, session, open.id(), null, 2);

    assertEquals(List.of("two", "three"), detail.messages().stream().map(SupportMessageView::body).toList());
    assertTrue(detail.hasMore());

    when(repository.position(open.id(), middle.id())).thenReturn(Optional.of(2L));
    when(repository.messagesBefore(open.id(), 2L, 101)).thenReturn(List.of(oldest));
    var older = service.ticket(member, session, open.id(), middle.id(), 1000);
    assertEquals(1, older.messages().size());
    assertFalse(older.hasMore());
    assertEquals("INVALID_REQUEST",
        code(() -> service.ticket(member, session, open.id(), UUID.randomUUID(), 50)));
  }

  @Test
  void theListIsClamped() {
    service.list(member, session, 0, -4);
    verify(repository).memberTickets(member, 1, 0);
    service.list(member, session, 5000, 7);
    verify(repository).memberTickets(member, 100, 7);
  }

  @Test
  void unstorableTextIsRefusedBeforeAnyTransaction() {
    var disguised = new ArrayList<String>();
    for (int c : new int[] {0x2028, 0x2029, 0x202A, 0x202D, 0x202E, 0x2066, 0x2069})
      disguised.add("a" + Character.toString(c) + "b");
    for (String subject : disguised)
      assertEquals("SUPPORT_SUBJECT_INVALID",
          code(() -> service.create(member, session, new CreateTicketRequest(request, subject, "body"))), subject);
    for (String subject : List.of("   ", "two\nlines", "tab\there", "nul\u0000", "x".repeat(121), "half \ud800"))
      assertEquals("SUPPORT_SUBJECT_INVALID",
          code(() -> service.create(member, session, new CreateTicketRequest(request, subject, "body"))), subject);
    for (String body : List.of(" \r\n ", "nul\u0000", "bell\u0007", "x".repeat(4001), "half \udc00")) {
      assertEquals("SUPPORT_MESSAGE_INVALID",
          code(() -> service.create(member, session, new CreateTicketRequest(request, "ok", body))));
      assertEquals("SUPPORT_MESSAGE_INVALID",
          code(() -> service.reply(member, session, open.id(), new ReplyRequest(request, body))));
    }
    verifyNoInteractions(repository, members, actors);
  }

  @Test
  void theLongestAcceptedTextIsCountedAfterLineEndingsAreNormalised() {
    String body = "a\r\n".repeat(1999) + "ab";
    var posted = service.create(member, session, new CreateTicketRequest(request, "x".repeat(120), body));
    assertEquals(4000, posted.message().body().length());
    assertEquals("a\tb 😀", Texts.body("a\tb 😀").orElseThrow());
    assertEquals("x".repeat(120), Texts.subject(" ".repeat(500) + "x".repeat(120) + "\r\n").orElseThrow());
    // Direction marks are ordinary in mixed Arabic and Latin text.
    String marked = "a" + Character.toString(0x200F) + "b";
    assertEquals(marked, Texts.subject(marked).orElseThrow());
  }

  @Test
  void aRefusedSessionOrMissingMembershipWritesNothing() {
    stored(open);
    doThrow(new IllegalStateException("FORBIDDEN")).when(actors).requireRole(member, session, "MEMBER");
    assertThrows(IllegalStateException.class, () -> service.create(member, session, creation()));
    assertThrows(IllegalStateException.class, () -> service.reply(member, session, open.id(), answer()));
    assertThrows(IllegalStateException.class, () -> service.close(member, session, open.id()));
    assertThrows(IllegalStateException.class, () -> service.list(member, session, 50, 0));
    verifyNoInteractions(repository);

    doNothing().when(actors).requireRole(member, session, "MEMBER");
    when(members.hold(member)).thenReturn(false);
    assertEquals("MEMBER_NOT_FOUND", code(() -> service.create(member, session, creation())));
    assertEquals("MEMBER_NOT_FOUND", code(() -> service.markRead(member, session, open.id(), null)));
    verifyNoInteractions(repository);
  }

  @Test
  void textsDoNotReachLogs() {
    var secret = new CreateTicketRequest(request, "private subject", "private body");
    var posted = service.create(member, session, secret);
    for (Object value : List.of(secret, new ReplyRequest(request, "private body"), posted, open))
      assertFalse(value.toString().contains("private"), value.toString());
  }
}
