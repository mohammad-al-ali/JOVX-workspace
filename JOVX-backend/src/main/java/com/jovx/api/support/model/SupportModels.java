package com.jovx.api.support.model;

import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

public final class SupportModels {
  private SupportModels() {}

  public static final int MAX_SUBJECT = 120;
  public static final int MAX_BODY = 4000;
  /** Tickets of one member that are not CLOSED. */
  public static final int MAX_OPEN_TICKETS = 3;
  /** Anti-flood: messages one member may send, openings included, within {@link #MESSAGE_WINDOW}. */
  public static final int MAX_MEMBER_MESSAGES = 20;
  public static final Duration MESSAGE_WINDOW = Duration.ofHours(1);

  /** A message from one side waits for the other; either side closes, only administration reopens. */
  public enum Status { WAITING_SUPPORT, WAITING_MEMBER, CLOSED }

  public enum SenderType {
    MEMBER, SUPPORT;

    /** The status a ticket takes when this side wrote its latest message. */
    public Status waitingFor() {
      return this == MEMBER ? Status.WAITING_SUPPORT : Status.WAITING_MEMBER;
    }
  }

  public record Ticket(
      UUID id, UUID member, String subject, Status status, Instant createdAt, Instant updatedAt,
      Instant lastMessageAt, Instant closedAt) {

    public static Ticket opened(UUID id, UUID member, String subject, Instant now) {
      return new Ticket(id, member, subject, Status.WAITING_SUPPORT, now, now, now, null);
    }

    public boolean closed() {
      return status == Status.CLOSED;
    }

    /** After a new message from one side. */
    public Ticket answered(SenderType sender, Instant now) {
      require(!closed());
      return new Ticket(id, member, subject, sender.waitingFor(), createdAt, now, now, null);
    }

    public Ticket close(Instant now) {
      require(!closed());
      return new Ticket(id, member, subject, Status.CLOSED, createdAt, now, lastMessageAt, now);
    }

    public Ticket reopen(SenderType lastSender, Instant now) {
      require(closed());
      return new Ticket(id, member, subject, lastSender.waitingFor(), createdAt, now, lastMessageAt, null);
    }

    private static void require(boolean allowed) {
      if (!allowed) throw new IllegalStateException("Transition not allowed");
    }

    @Override
    public String toString() {
      return "Ticket[id=" + id + ", status=" + status + ", redacted]";
    }
  }

  /** {@code sender} is the account that wrote it; {@code requestId} identifies the command that did. */
  public record Message(
      UUID id, UUID ticketId, UUID requestId, boolean opensTicket, SenderType senderType, UUID sender, String body,
      Instant createdAt, Instant readByMemberAt, Instant readByAdminAt) {

    public static Message written(UUID ticketId, UUID requestId, boolean opensTicket, SenderType type, UUID sender,
        String body, Instant now) {
      return new Message(UUID.randomUUID(), ticketId, requestId, opensTicket, type, sender, body, now, null, null);
    }

    @Override
    public String toString() {
      return "Message[id=" + id + ", redacted]";
    }
  }

  /** A ticket in a list, with the number of messages of the other side its reader has not marked read. */
  public record ListedTicket(Ticket ticket, int unread) {}

  /** What may be stored as a subject or a message body. */
  public static final class Texts {
    private Texts() {}

    /** One line, surrounding blank space removed; empty when it may not be stored. */
    public static Optional<String> subject(String value) {
      return accepted(value.strip(), MAX_SUBJECT, false).filter(Texts::keepsItsLine);
    }

    /**
     * No line or paragraph separator, and none of the characters that embed, override or isolate text
     * direction, which could disguise what a list of subjects shows.
     */
    private static boolean keepsItsLine(String text) {
      return text.codePoints().noneMatch(c -> (c >= 0x2028 && c <= 0x202E) || (c >= 0x2066 && c <= 0x2069));
    }

    /** Line endings become {@code \n}, so the same text sent from any device compares equal. */
    public static Optional<String> body(String value) {
      return accepted(value.replace("\r\n", "\n").replace('\r', '\n').strip(), MAX_BODY, true);
    }

    /** No control characters (the database cannot store NUL) and no broken surrogate pairs. */
    private static Optional<String> accepted(String text, int max, boolean multiline) {
      boolean plain = text.codePoints().allMatch(c -> (multiline && (c == '\n' || c == '\t'))
          || (!Character.isISOControl(c) && Character.getType(c) != Character.SURROGATE));
      return !text.isEmpty() && text.length() <= max && plain ? Optional.of(text) : Optional.empty();
    }
  }
}
