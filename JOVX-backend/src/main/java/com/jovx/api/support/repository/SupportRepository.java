package com.jovx.api.support.repository;

import com.jovx.api.support.model.SupportModels.*;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

/** Module-owned tables: support_tickets, support_messages. */
@Repository
@Profile("local-postgres")
public class SupportRepository {
  private static final String TICKET_COLUMNS =
      "id,member_account_id,subject,status,created_at,updated_at,last_message_at,closed_at";
  private static final String MESSAGE_COLUMNS = "id,ticket_id,request_id,opens_ticket,sender_type,sender_account_id,"
      + "body,created_at,read_by_member_at,read_by_admin_at";
  private static final String NEWEST_FIRST = " ORDER BY t.last_message_at DESC,t.id DESC LIMIT ? OFFSET ?";
  private final JdbcTemplate jdbc;

  public SupportRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- locks, held until the transaction ends ----

  /** Serializes everything that changes how many open tickets or recent messages one member has. */
  public void lockMemberTickets(UUID member) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", "support-member:" + member);
  }

  /** Serializes work on one client request id (no row needed yet). */
  public void lockRequest(UUID request) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", request.toString());
  }

  // ---- tickets ----

  public Optional<Ticket> ticket(UUID id) {
    return first(jdbc.query("SELECT " + TICKET_COLUMNS + " FROM support_tickets WHERE id=?", TICKET, id.toString()));
  }

  public Optional<Ticket> lockTicket(UUID id) {
    return first(jdbc.query("SELECT " + TICKET_COLUMNS + " FROM support_tickets WHERE id=? FOR UPDATE", TICKET,
        id.toString()));
  }

  /** Tickets of the member that are not closed. */
  public int openTickets(UUID member) {
    return jdbc.queryForObject("SELECT COUNT(*) FROM support_tickets WHERE member_account_id=? AND status<>'CLOSED'",
        Integer.class, member.toString());
  }

  public void insert(Ticket t) {
    jdbc.update("INSERT INTO support_tickets(" + TICKET_COLUMNS + ") VALUES (?,?,?,?,?,?,?,?)",
        t.id().toString(), t.member().toString(), t.subject(), t.status().name(), ts(t.createdAt()), ts(t.updatedAt()),
        ts(t.lastMessageAt()), ts(t.closedAt()));
  }

  /** Stores a new state; the caller holds the row lock. */
  public void update(Ticket t) {
    if (jdbc.update("UPDATE support_tickets SET status=?,updated_at=?,last_message_at=?,closed_at=? WHERE id=?",
        t.status().name(), ts(t.updatedAt()), ts(t.lastMessageAt()), ts(t.closedAt()), t.id().toString()) != 1)
      throw new IllegalStateException("Support ticket was not updated");
  }

  /** The member's tickets, newest activity first, each counting the support messages the member has not read. */
  public List<ListedTicket> memberTickets(UUID member, int limit, int offset) {
    return jdbc.query(listSql("SUPPORT", "read_by_member_at") + " WHERE t.member_account_id=?" + NEWEST_FIRST, LISTED,
        member.toString(), limit, offset);
  }

  /** Every member's tickets; a null status means all. Counts the member messages support has not read. */
  public List<ListedTicket> allTickets(Status status, int limit, int offset) {
    var sql = listSql("MEMBER", "read_by_admin_at");
    return status == null
        ? jdbc.query(sql + NEWEST_FIRST, LISTED, limit, offset)
        : jdbc.query(sql + " WHERE t.status=?" + NEWEST_FIRST, LISTED, status.name(), limit, offset);
  }

  /** Both arguments are constants of this class, never input. */
  private static String listSql(String sender, String readColumn) {
    return "SELECT t.id,t.member_account_id,t.subject,t.status,t.created_at,t.updated_at,t.last_message_at,t.closed_at,"
        + "(SELECT COUNT(*) FROM support_messages m WHERE m.ticket_id=t.id AND m.sender_type='" + sender
        + "' AND m." + readColumn + " IS NULL) FROM support_tickets t";
  }

  // ---- messages ----

  public void insert(Message m) {
    jdbc.update("INSERT INTO support_messages(" + MESSAGE_COLUMNS + ") VALUES (?,?,?,?,?,?,?,?,?,?)",
        m.id().toString(), m.ticketId().toString(), m.requestId().toString(), m.opensTicket(), m.senderType().name(),
        m.sender().toString(), m.body(), ts(m.createdAt()), ts(m.readByMemberAt()), ts(m.readByAdminAt()));
  }

  public Optional<Message> messageByRequest(UUID request) {
    return first(jdbc.query("SELECT " + MESSAGE_COLUMNS + " FROM support_messages WHERE request_id=?", MESSAGE,
        request.toString()));
  }

  /** Where a message stands in its ticket; empty when the ticket has no such message. */
  public Optional<Long> position(UUID ticket, UUID message) {
    return first(jdbc.queryForList("SELECT seq FROM support_messages WHERE id=? AND ticket_id=?", Long.class,
        message.toString(), ticket.toString()));
  }

  /** When a message of the ticket was written; empty when the ticket has no such message. */
  public Optional<Instant> writtenAt(UUID ticket, UUID message) {
    return first(jdbc.query("SELECT created_at FROM support_messages WHERE id=? AND ticket_id=?",
        (r, i) -> instant(r, 1), message.toString(), ticket.toString()));
  }

  /** Up to {@code limit} messages older than the position (null: from the latest), newest first. */
  public List<Message> messagesBefore(UUID ticket, Long position, int limit) {
    var sql = "SELECT " + MESSAGE_COLUMNS + " FROM support_messages WHERE ticket_id=?";
    return position == null
        ? jdbc.query(sql + " ORDER BY seq DESC LIMIT ?", MESSAGE, ticket.toString(), limit)
        : jdbc.query(sql + " AND seq<? ORDER BY seq DESC LIMIT ?", MESSAGE, ticket.toString(), position, limit);
  }

  public Optional<SenderType> lastSender(UUID ticket) {
    return first(jdbc.queryForList(
            "SELECT sender_type FROM support_messages WHERE ticket_id=? ORDER BY seq DESC LIMIT 1", String.class,
            ticket.toString()))
        .map(SenderType::valueOf);
  }

  public int memberMessagesSince(UUID member, Instant since) {
    return jdbc.queryForObject("SELECT COUNT(*) FROM support_messages WHERE sender_account_id=? AND sender_type='MEMBER'"
        + " AND created_at>?", Integer.class, member.toString(), ts(since));
  }

  public void markReadByMember(UUID ticket, long upTo, Instant now) {
    jdbc.update("UPDATE support_messages SET read_by_member_at=? WHERE ticket_id=? AND sender_type='SUPPORT'"
        + " AND read_by_member_at IS NULL AND seq<=?", ts(now), ticket.toString(), upTo);
  }

  public void markReadByAdmin(UUID ticket, long upTo, Instant now) {
    jdbc.update("UPDATE support_messages SET read_by_admin_at=? WHERE ticket_id=? AND sender_type='MEMBER'"
        + " AND read_by_admin_at IS NULL AND seq<=?", ts(now), ticket.toString(), upTo);
  }

  // ---- account deletion ----

  /** Messages first: they refer to their ticket. */
  public void eraseMember(UUID member) {
    jdbc.update("DELETE FROM support_messages WHERE ticket_id IN"
        + " (SELECT id FROM support_tickets WHERE member_account_id=?)", member.toString());
    jdbc.update("DELETE FROM support_tickets WHERE member_account_id=?", member.toString());
  }

  // ---- mapping ----

  private static final RowMapper<Ticket> TICKET = (r, i) -> new Ticket(uuid(r, 1), uuid(r, 2), r.getString(3),
      Status.valueOf(r.getString(4)), instant(r, 5), instant(r, 6), instant(r, 7), instant(r, 8));
  private static final RowMapper<ListedTicket> LISTED =
      (r, i) -> new ListedTicket(TICKET.mapRow(r, i), r.getInt(9));
  private static final RowMapper<Message> MESSAGE = (r, i) -> new Message(uuid(r, 1), uuid(r, 2), uuid(r, 3),
      r.getBoolean(4), SenderType.valueOf(r.getString(5)), uuid(r, 6), r.getString(7), instant(r, 8), instant(r, 9),
      instant(r, 10));

  private static UUID uuid(ResultSet r, int column) throws SQLException {
    return UUID.fromString(r.getString(column).strip());
  }

  private static Instant instant(ResultSet r, int column) throws SQLException {
    Timestamp v = r.getTimestamp(column);
    return v == null ? null : v.toInstant();
  }

  private static Timestamp ts(Instant v) {
    return v == null ? null : Timestamp.from(v);
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
