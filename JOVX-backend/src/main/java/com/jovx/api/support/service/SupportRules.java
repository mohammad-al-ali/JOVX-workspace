package com.jovx.api.support.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.support.dto.SupportDtos.SupportMessageView;
import com.jovx.api.support.model.SupportModels.*;
import com.jovx.api.support.repository.SupportRepository;
import java.time.Clock;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;

/** What the member's and administration's sides share. */
final class SupportRules {
  static final int MAX_PAGE = 100;

  private SupportRules() {}

  /** Messages oldest first; {@code hasMore} when older ones exist. */
  record Page(List<SupportMessageView> messages, boolean hasMore) {}

  static Page page(SupportRepository repository, UUID ticket, UUID before, int limit) {
    int size = limit(limit);
    Long position = before == null ? null : position(repository, ticket, before);
    var found = repository.messagesBefore(ticket, position, size + 1);
    var newest = found.subList(0, Math.min(size, found.size()));
    return new Page(newest.reversed().stream().map(SupportMessageView::of).toList(), found.size() > size);
  }

  /** The last position to mark as read: the named message's, or every message when none is named. */
  static long readUpTo(SupportRepository repository, UUID ticket, UUID upToMessage) {
    return upToMessage == null ? Long.MAX_VALUE : position(repository, ticket, upToMessage);
  }

  /** A message that is unknown or belongs to another ticket is an invalid request. */
  private static long position(SupportRepository repository, UUID ticket, UUID message) {
    return repository.position(ticket, message).orElseThrow(() -> error(Kind.INVALID, "INVALID_REQUEST"));
  }

  /**
   * The message an earlier delivery of this request wrote, if any. The same request id for another
   * ticket, sender, kind of command or text is a different operation and is refused.
   *
   * @param ticket the ticket replied to; null when opening one
   */
  static Optional<Message> replay(SupportRepository repository, UUID request, SenderType type, UUID sender,
      UUID ticket, String body) {
    var earlier = repository.messageByRequest(request);
    earlier.ifPresent(m -> {
      if (m.opensTicket() != (ticket == null) || m.senderType() != type || !m.sender().equals(sender)
          || (ticket != null && !m.ticketId().equals(ticket)) || !m.body().equals(body))
        throw reused();
    });
    return earlier;
  }

  static String subject(String value) {
    return Texts.subject(value).orElseThrow(() -> error(Kind.INVALID, "SUPPORT_SUBJECT_INVALID"));
  }

  static String body(String value) {
    return Texts.body(value).orElseThrow(() -> error(Kind.INVALID, "SUPPORT_MESSAGE_INVALID"));
  }

  static int limit(int value) {
    return Math.max(1, Math.min(value, MAX_PAGE));
  }

  static Instant now(Clock clock) {
    return clock.instant().truncatedTo(ChronoUnit.MICROS);
  }

  static DomainException notFound() {
    return error(Kind.NOT_FOUND, "SUPPORT_TICKET_NOT_FOUND");
  }

  static DomainException closed() {
    return error(Kind.CONFLICT, "SUPPORT_TICKET_CLOSED");
  }

  static DomainException ticketLimit() {
    return error(Kind.CONFLICT, "SUPPORT_TICKET_LIMIT_REACHED");
  }

  static DomainException reused() {
    return error(Kind.CONFLICT, "REQUEST_ID_REUSED");
  }

  static DomainException error(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
