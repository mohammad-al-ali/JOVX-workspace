package com.jovx.api.membership.repository;

import com.jovx.api.membership.model.RenewalRequests.*;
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

/** {@code membership_renewal_requests} (V39). */
@Repository
@Profile("local-postgres")
public class RenewalRequestRepository {
  private static final String COLUMNS =
      "r.id,r.client_key,r.member_account_id,r.plan_id,r.price_amount,r.currency,r.duration_months,"
          + "r.previous_expires_at,r.status,r.requested_at,r.reviewed_by,r.reviewed_at,r.review_note,r.new_expires_at";
  private static final RowMapper<RenewalRequest> ROW = RenewalRequestRepository::row;
  private final JdbcTemplate jdbc;

  public RenewalRequestRepository(DataSource source) {
    this.jdbc = new JdbcTemplate(source);
  }

  public void insert(RenewalRequest r) {
    jdbc.update("INSERT INTO membership_renewal_requests(id,client_key,member_account_id,plan_id,price_amount,currency,"
            + "duration_months,previous_expires_at,status,requested_at) VALUES (?,?,?,?,?,?,?,?,?,?)",
        r.id().toString(), r.clientKey().toString(), r.member().toString(), r.planId().toString(), r.priceAmount(),
        r.currency(), r.durationMonths(), ts(r.previousExpiresAt()), r.status().name(), ts(r.requestedAt()));
  }

  public Optional<RenewalRequest> byClientKey(UUID member, UUID clientKey) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM membership_renewal_requests r"
        + " WHERE r.member_account_id=? AND r.client_key=?", ROW, member.toString(), clientKey.toString()));
  }

  /** The pending request, or else the most recent one; empty when the member never asked. */
  public Optional<RenewalRequest> current(UUID member) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM membership_renewal_requests r WHERE r.member_account_id=?"
        + " ORDER BY (r.status='PENDING') DESC, r.requested_at DESC LIMIT 1", ROW, member.toString()));
  }

  public Optional<RenewalRequest> pending(UUID member) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM membership_renewal_requests r"
        + " WHERE r.member_account_id=? AND r.status='PENDING'", ROW, member.toString()));
  }

  public Optional<RenewalRequest> forUpdate(UUID id) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM membership_renewal_requests r WHERE r.id=? FOR UPDATE",
        ROW, id.toString()));
  }

  public void approve(UUID id, UUID actor, Instant now, String note, Instant newExpiresAt) {
    jdbc.update("UPDATE membership_renewal_requests SET status='APPROVED',reviewed_by=?,reviewed_at=?,review_note=?,"
        + "new_expires_at=? WHERE id=? AND status='PENDING'", actor.toString(), ts(now), note, ts(newExpiresAt),
        id.toString());
  }

  public void reject(UUID id, UUID actor, Instant now, String note) {
    jdbc.update("UPDATE membership_renewal_requests SET status='REJECTED',reviewed_by=?,reviewed_at=?,review_note=?"
        + " WHERE id=? AND status='PENDING'", actor.toString(), ts(now), note, id.toString());
  }

  /**
   * Newest first. The member-number filter matches the whole number (the Admin app's member screens still read
   * Supabase, whose ids differ; the number is the same in both).
   */
  public List<RenewalRequest> list(RenewalStatus status, String memberNumber, int offset, int limit) {
    var sql = new StringBuilder("SELECT " + COLUMNS + " FROM membership_renewal_requests r");
    var args = new ArrayList<Object>();
    if (memberNumber != null) sql.append(" JOIN members m ON m.account_id=r.member_account_id");
    sql.append(" WHERE r.status=?");
    args.add(status.name());
    if (memberNumber != null) {
      sql.append(" AND m.member_number=?");
      args.add(memberNumber);
    }
    sql.append(status == RenewalStatus.PENDING ? " ORDER BY r.requested_at, r.id" : " ORDER BY r.reviewed_at DESC, r.id");
    sql.append(" OFFSET ? LIMIT ?");
    args.add(offset);
    args.add(limit);
    return jdbc.query(sql.toString(), ROW, args.toArray());
  }

  /** Part of deleting the member: a waiting request is closed, and the notes staff wrote may name people. */
  public void closeFor(UUID member, Instant now) {
    jdbc.update("UPDATE membership_renewal_requests SET status='CANCELLED',reviewed_at=? WHERE member_account_id=?"
        + " AND status='PENDING'", ts(now), member.toString());
    jdbc.update("UPDATE membership_renewal_requests SET review_note=NULL WHERE member_account_id=?"
        + " AND review_note IS NOT NULL", member.toString());
  }

  private static RenewalRequest row(ResultSet r, int i) throws SQLException {
    return new RenewalRequest(uuid(r, 1), uuid(r, 2), uuid(r, 3), uuid(r, 4), r.getLong(5), r.getString(6).strip(),
        r.getInt(7), instant(r, 8), RenewalStatus.valueOf(r.getString(9)), instant(r, 10), uuid(r, 11),
        instant(r, 12), r.getString(13), instant(r, 14));
  }

  private static UUID uuid(ResultSet r, int column) throws SQLException {
    String value = r.getString(column);
    return value == null ? null : UUID.fromString(value.strip());
  }

  private static Instant instant(ResultSet r, int column) throws SQLException {
    Timestamp value = r.getTimestamp(column);
    return value == null ? null : value.toInstant();
  }

  private static Timestamp ts(Instant value) {
    return value == null ? null : Timestamp.from(value);
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.get(0));
  }
}
