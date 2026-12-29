package com.jovx.api.support.service;

import static com.jovx.api.support.service.SupportRules.*;

import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.security.api.ErasedAccounts;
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
 * Customer service: SUPER_ADMIN, or ADMIN with {@code support.manage}.
 *
 * <p>Every write first holds the ticket owner's deletion lock, so a completed deletion leaves nothing to
 * write to, and then the owner's account. Then: the member's ticket lock (reopening), the request id, the
 * ticket. The account comes before the ticket because the member's own commands lock them in that order
 * and notifying the member needs the account.
 */
@Service
@Profile("local-postgres")
public class SupportAdministrationService {
  static final String PERMISSION = "support.manage";
  /** The notification says only that there is an answer: ticket text stays out of pushes and inboxes. */
  static final String REPLY_TITLE = "خدمة العملاء";
  static final String REPLY_BODY = "وصلك رد جديد من خدمة العملاء.";

  private final SupportRepository repository;
  private final AdministrationAccess access;
  private final AccountDirectory directory;
  private final MemberRecords members;
  private final PartnerLookup partners;
  private final ErasedAccounts accounts;
  private final Notifier notifier;
  private final TransactionTemplate tx;
  private final Clock clock;

  public SupportAdministrationService(SupportRepository repository, AdministrationAccess access,
      AccountDirectory directory, MemberRecords members, PartnerLookup partners, ErasedAccounts accounts,
      Notifier notifier,
      @Qualifier("supportTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.access = access; this.directory = directory; this.members = members;
    this.partners = partners;
    this.accounts = accounts; this.notifier = notifier; this.tx = tx; this.clock = clock;
  }

  /** Newest activity first; {@code status} null or blank means all; the page is clamped to 1..100. */
  public List<AdminSupportTicketSummaryView> list(UUID actor, UUID sid, String status, int limit, int offset) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var rows = repository.allTickets(filter(status), limit(limit), Math.max(0, offset));
      var people = people(rows.stream().map(r -> r.ticket().member()).distinct().toList());
      return rows.stream().map(r -> {
        var t = r.ticket();
        var who = people.getOrDefault(t.member(), Person.UNKNOWN);
        return new AdminSupportTicketSummaryView(t.id(), t.subject(), t.status(), t.createdAt(), t.lastMessageAt(),
            r.unread(), t.member(), who.number(), who.name(), who.phone(), who.type());
      }).toList();
    });
  }

  /** Reading changes nothing; {@link #markRead} records that support saw the member's messages. */
  public AdminSupportTicketDetailView ticket(UUID actor, UUID sid, UUID id, UUID before, int limit) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var ticket = repository.ticket(id).orElseThrow(SupportRules::notFound);
      var page = page(repository, id, before, limit);
      return new AdminSupportTicketDetailView(view(ticket), page.messages(), page.hasMore());
    });
  }

  /**
   * Answers the member and notifies them in the same transaction. A retry returns the message already
   * written and notifies nobody again.
   */
  public AdminSupportPostView reply(UUID actor, UUID sid, UUID id, ReplyRequest request) {
    String body = body(request.body());
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      hold(id);
      repository.lockRequest(request.requestId());
      var replay = replay(repository, request.requestId(), SenderType.SUPPORT, actor, id, body);
      if (replay.isPresent())
        return posted(repository.ticket(id).orElseThrow(SupportRules::notFound), replay.get());
      var ticket = repository.lockTicket(id).orElseThrow(SupportRules::notFound);
      if (ticket.closed()) throw closed();
      Instant now = now(clock);
      var answered = ticket.answered(SenderType.SUPPORT, now);
      var message = Message.written(id, request.requestId(), false, SenderType.SUPPORT, actor, body, now);
      repository.insert(message);
      repository.update(answered);
      notifier.notify(ticket.member(), Notifier.SUPPORT_REPLY, REPLY_TITLE, REPLY_BODY,
          Map.of("ticketId", id.toString()), now);
      return posted(answered, message);
    });
  }

  /**
   * Marks the ticket's member messages as read by support, up to {@code upTo} or all of them when it is
   * null. Repeating it changes nothing.
   */
  public void markRead(UUID actor, UUID sid, UUID id, UUID upTo) {
    tx.executeWithoutResult(s -> {
      access.require(actor, sid, PERMISSION);
      hold(id);
      repository.markReadByAdmin(id, readUpTo(repository, id, upTo), now(clock));
    });
  }

  /** Closing a closed ticket returns it unchanged. */
  public AdminSupportTicketView close(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      hold(id);
      var ticket = repository.lockTicket(id).orElseThrow(SupportRules::notFound);
      if (ticket.closed()) return view(ticket);
      var closed = ticket.close(now(clock));
      repository.update(closed);
      return view(closed);
    });
  }

  /**
   * Opens a closed ticket again, waiting for whoever did not write last; an open ticket is returned
   * unchanged. The member's limit on open tickets applies here too.
   */
  public AdminSupportTicketView reopen(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      UUID member = hold(id);
      repository.lockMemberTickets(member);
      var ticket = repository.lockTicket(id).orElseThrow(SupportRules::notFound);
      if (!ticket.closed()) return view(ticket);
      if (repository.openTickets(member) >= SupportModels.MAX_OPEN_TICKETS) throw ticketLimit();
      var reopened = ticket.reopen(repository.lastSender(id).orElse(SenderType.MEMBER), now(clock));
      repository.update(reopened);
      return view(reopened);
    });
  }

  /**
   * Holds the ticket's owner against deletion, then the owner's account against the member's own commands,
   * before any ticket lock. A ticket of a deleted member no longer exists.
   */
  private UUID hold(UUID ticket) {
    UUID member = repository.ticket(ticket).orElseThrow(SupportRules::notFound).member();
    boolean known = members.hold(member) || partners.ownedBy(member).isPresent();
    if (!known || accounts.erased(member)) throw notFound();
    return member;
  }

  private AdminSupportPostView posted(Ticket ticket, Message message) {
    return new AdminSupportPostView(view(ticket), SupportMessageView.of(message));
  }

  private AdminSupportTicketView view(Ticket t) {
    var who = people(List.of(t.member())).getOrDefault(t.member(), Person.UNKNOWN);
    return new AdminSupportTicketView(t.id(), t.subject(), t.status(), t.createdAt(), t.updatedAt(), t.lastMessageAt(),
        t.closedAt(), t.member(), who.number(), who.name(), who.phone(), who.type());
  }

  /** Read live, never copied into tickets; an account deleted meanwhile has no entry. */
  private Map<UUID, Person> people(List<UUID> accounts) {
    if (accounts.isEmpty()) return Map.of();
    var numbers = members.memberNumbers(accounts);
    var owned = new HashMap<UUID, String>();
    for (UUID account : accounts)
      if (!numbers.containsKey(account)) partners.ownedBy(account).ifPresent(p -> owned.put(account, p.name()));
    if (numbers.isEmpty() && owned.isEmpty()) return Map.of();
    var known = new HashSet<>(numbers.keySet());
    known.addAll(owned.keySet());
    var summaries = directory.summaries(known);
    var result = new HashMap<UUID, Person>();
    owned.forEach((account, name) -> {
      var summary = summaries.get(account);
      result.put(account, new Person(null, name, summary == null ? null : summary.phone(), CustomerType.PARTNER));
    });
    numbers.forEach((account, number) -> {
      var summary = summaries.get(account);
      result.put(account, new Person(number, summary == null ? null : summary.name(),
          summary == null ? null : summary.phone(), CustomerType.MEMBER));
    });
    return result;
  }

  private record Person(String number, String name, String phone, CustomerType type) {
    static final Person UNKNOWN = new Person(null, null, null, CustomerType.MEMBER);
  }

  private static Status filter(String status) {
    if (status == null || status.isBlank()) return null;
    try {
      return Status.valueOf(status);
    } catch (IllegalArgumentException ex) {
      throw error(Kind.INVALID, "INVALID_REQUEST");
    }
  }
}
