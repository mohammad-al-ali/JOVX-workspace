package com.jovx.api.support.service;

import com.jovx.api.common.i18n.LocalizedText;
import static com.jovx.api.support.service.SupportRules.*;

import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.api.SupportReplyReads;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.support.dto.SupportDtos.*;
import com.jovx.api.support.model.SupportModels;
import com.jovx.api.support.model.SupportModels.*;
import com.jovx.api.support.repository.SupportRepository;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The member's own tickets; another member's ticket does not exist for them.
 *
 * <p>Lock order of every write: the member's deletion lock, the account (the session re-check), the
 * member's ticket lock when counts matter, the request id, the ticket. A deletion takes the first two in
 * that order.
 */
@Service
@Profile("local-postgres")
public class MemberSupportService {
  private static final String ROLE = "MEMBER";

  private final SupportRepository repository;
  private final ActorAccess actors;
  private final MemberRecords members;
  private final SupportReplyReads replyNotices;
  private final AdminNotifier admins;
  private final TransactionTemplate tx;
  private final Clock clock;

  public MemberSupportService(SupportRepository repository, ActorAccess actors, MemberRecords members,
      SupportReplyReads replyNotices, AdminNotifier admins,
      @Qualifier("supportTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.actors = actors; this.members = members; this.replyNotices = replyNotices;
    this.admins = admins; this.tx = tx; this.clock = clock;
  }

  /** Newest activity first; the page is clamped to 1..100. */
  public List<SupportTicketSummaryView> list(UUID actor, UUID sid, int limit, int offset) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, ROLE);
      return repository.memberTickets(actor, limit(limit), Math.max(0, offset)).stream()
          .map(SupportTicketSummaryView::of).toList();
    });
  }

  /** Reading changes nothing; {@link #markRead} records that the member saw the answers. */
  public SupportTicketDetailView ticket(UUID actor, UUID sid, UUID id, UUID before, int limit) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, ROLE);
      var ticket = own(actor, repository.ticket(id));
      var page = page(repository, id, before, limit);
      return new SupportTicketDetailView(SupportTicketView.of(ticket), page.messages(), page.hasMore());
    });
  }

  /** Those who handle support hear that a member wrote; the notice carries the subject, never the message. */
  private void tellSupport(Ticket ticket, Instant now) {
    admins.toHolders(SupportAdministrationService.PERMISSION, null, Notifier.ADMIN_SUPPORT_MESSAGE,
        LocalizedText.of("notification.admin.support-message.title"), LocalizedText.literal(ticket.subject()), Map.of("ticketId", ticket.id().toString()), now);
  }

  /** Opens a ticket with its first message. A retry returns the ticket the first delivery opened. */
  public SupportPostView create(UUID actor, UUID sid, CreateTicketRequest request) {
    String subject = subject(request.subject());
    String body = body(request.body());
    return tx.execute(s -> {
      requireWriter(actor, sid);
      repository.lockMemberTickets(actor);
      repository.lockRequest(request.requestId());
      var replay = replay(repository, request.requestId(), SenderType.MEMBER, actor, null, body);
      if (replay.isPresent()) {
        var opened = own(actor, repository.ticket(replay.get().ticketId()));
        if (!opened.subject().equals(subject)) throw reused();
        return posted(opened, replay.get());
      }
      if (repository.openTickets(actor) >= SupportModels.MAX_OPEN_TICKETS) throw ticketLimit();
      Instant now = now(clock);
      requireMessageAllowance(actor, now);
      var ticket = Ticket.opened(UUID.randomUUID(), actor, subject, now);
      var message = Message.written(ticket.id(), request.requestId(), true, SenderType.MEMBER, actor, body, now);
      repository.insert(ticket);
      repository.insert(message);
      tellSupport(ticket, now);
      return posted(ticket, message);
    });
  }

  /** A retry returns the message already written, even if the ticket has been closed since. */
  public SupportPostView reply(UUID actor, UUID sid, UUID id, ReplyRequest request) {
    String body = body(request.body());
    return tx.execute(s -> {
      requireWriter(actor, sid);
      repository.lockMemberTickets(actor);
      own(actor, repository.ticket(id));
      repository.lockRequest(request.requestId());
      var replay = replay(repository, request.requestId(), SenderType.MEMBER, actor, id, body);
      if (replay.isPresent()) return posted(own(actor, repository.ticket(id)), replay.get());
      var ticket = own(actor, repository.lockTicket(id));
      if (ticket.closed()) throw closed();
      Instant now = now(clock);
      requireMessageAllowance(actor, now);
      var answered = ticket.answered(SenderType.MEMBER, now);
      var message = Message.written(id, request.requestId(), false, SenderType.MEMBER, actor, body, now);
      repository.insert(message);
      repository.update(answered);
      tellSupport(answered, now);
      return posted(answered, message);
    });
  }

  /**
   * Marks the ticket's support messages as read by the member, up to {@code upTo} or all of them when it
   * is null, together with the notifications of the replies written no later than that. Repeating it
   * changes nothing.
   */
  public void markRead(UUID actor, UUID sid, UUID id, UUID upTo) {
    tx.executeWithoutResult(s -> {
      requireWriter(actor, sid);
      own(actor, repository.ticket(id));
      long position = readUpTo(repository, id, upTo);
      Instant shownUpTo = upTo == null ? null : repository.writtenAt(id, upTo).orElseThrow(SupportRules::notFound);
      Instant now = now(clock);
      repository.markReadByMember(id, position, now);
      replyNotices.markSupportRepliesRead(actor, id, shownUpTo, now);
    });
  }

  /** Closing a closed ticket returns it unchanged. */
  public SupportTicketView close(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      requireWriter(actor, sid);
      // Checked before locking, so nobody can hold another member's ticket.
      own(actor, repository.ticket(id));
      var ticket = own(actor, repository.lockTicket(id));
      if (ticket.closed()) return SupportTicketView.of(ticket);
      var closed = ticket.close(now(clock));
      repository.update(closed);
      return SupportTicketView.of(closed);
    });
  }

  private void requireWriter(UUID actor, UUID sid) {
    // Held before the account row that the session check locks. A deleted account then fails that check.
    boolean member = members.hold(actor);
    actors.requireRole(actor, sid, ROLE);
    if (!member) throw error(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
  }

  private void requireMessageAllowance(UUID actor, Instant now) {
    if (repository.memberMessagesSince(actor, now.minus(SupportModels.MESSAGE_WINDOW))
        >= SupportModels.MAX_MEMBER_MESSAGES)
      throw error(Kind.CONFLICT, "SUPPORT_MESSAGE_LIMIT_REACHED");
  }

  private static Ticket own(UUID actor, Optional<Ticket> found) {
    return found.filter(t -> t.member().equals(actor)).orElseThrow(SupportRules::notFound);
  }

  private static SupportPostView posted(Ticket ticket, Message message) {
    return new SupportPostView(SupportTicketView.of(ticket), SupportMessageView.of(message));
  }
}
