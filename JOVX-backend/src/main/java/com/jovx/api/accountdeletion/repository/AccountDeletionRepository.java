package com.jovx.api.accountdeletion.repository;

import com.jovx.api.accountdeletion.model.AccountDeletionModels.*;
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

/** Module-owned table: account_deletion_requests. */
@Repository
@Profile("local-postgres")
public class AccountDeletionRepository {
  private static final String COLUMNS =
      "id,request_ref,member_account_id,status,source,requested_at,updated_at,handled_by,completed_at,error_code";
  private final JdbcTemplate jdbc;

  public AccountDeletionRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  public long nextRefNumber() {
    return jdbc.queryForObject("SELECT nextval('account_deletion_ref_seq')", Long.class);
  }

  public Optional<DeletionRequest> find(UUID id) {
    return first("SELECT " + COLUMNS + " FROM account_deletion_requests WHERE id=?", id);
  }

  public Optional<DeletionRequest> lock(UUID id) {
    return first("SELECT " + COLUMNS + " FROM account_deletion_requests WHERE id=? FOR UPDATE", id);
  }

  public Optional<DeletionRequest> latest(UUID member) {
    return first(latestSql(), member);
  }

  public Optional<DeletionRequest> lockLatest(UUID member) {
    return first(latestSql() + " FOR UPDATE", member);
  }

  private static String latestSql() {
    return "SELECT " + COLUMNS + " FROM account_deletion_requests WHERE member_account_id=?"
        + " ORDER BY requested_at DESC,request_ref DESC LIMIT 1";
  }

  /** The PENDING or PROCESSING request; the database allows at most one per account. */
  public Optional<DeletionRequest> open(UUID member) {
    return first("SELECT " + COLUMNS + " FROM account_deletion_requests WHERE member_account_id=?"
        + " AND status IN ('PENDING','PROCESSING')", member);
  }

  public void insert(DeletionRequest r) {
    jdbc.update("INSERT INTO account_deletion_requests(" + COLUMNS + ") VALUES (?,?,?,?,?,?,?,?,?,?)",
        r.id().toString(), r.requestRef(), r.member().toString(), r.status().name(), r.source().name(),
        ts(r.requestedAt()), ts(r.updatedAt()), text(r.handledBy()), ts(r.completedAt()), r.errorCode());
  }

  /** Stores a transition; the caller holds the row lock. */
  public void update(DeletionRequest r) {
    if (jdbc.update("UPDATE account_deletion_requests SET status=?,updated_at=?,handled_by=?,completed_at=?,error_code=?"
            + " WHERE id=?",
        r.status().name(), ts(r.updatedAt()), text(r.handledBy()), ts(r.completedAt()), r.errorCode(),
        r.id().toString()) != 1)
      throw new IllegalStateException("Deletion request was not updated");
  }

  /** Newest first; a null status means every status. */
  public List<DeletionRequest> list(Status status, int limit, int offset) {
    var args = new ArrayList<Object>();
    var sql = new StringBuilder("SELECT " + COLUMNS + " FROM account_deletion_requests");
    if (status != null) {
      sql.append(" WHERE status=?");
      args.add(status.name());
    }
    sql.append(" ORDER BY requested_at DESC,request_ref DESC LIMIT ? OFFSET ?");
    args.add(limit);
    args.add(offset);
    return jdbc.query(sql.toString(), REQUEST, args.toArray());
  }

  private Optional<DeletionRequest> first(String sql, UUID key) {
    return jdbc.query(sql, REQUEST, key.toString()).stream().findFirst();
  }

  private static final RowMapper<DeletionRequest> REQUEST = (r, i) -> new DeletionRequest(
      uuid(r, 1), r.getString(2), uuid(r, 3), Status.valueOf(r.getString(4)), Source.valueOf(r.getString(5)),
      instant(r, 6), instant(r, 7), uuid(r, 8), instant(r, 9), r.getString(10));

  private static UUID uuid(ResultSet r, int column) throws SQLException {
    String v = r.getString(column);
    return v == null ? null : UUID.fromString(v.strip());
  }

  private static Instant instant(ResultSet r, int column) throws SQLException {
    Timestamp v = r.getTimestamp(column);
    return v == null ? null : v.toInstant();
  }

  private static Timestamp ts(Instant v) {
    return v == null ? null : Timestamp.from(v);
  }

  private static String text(UUID v) {
    return v == null ? null : v.toString();
  }
}
