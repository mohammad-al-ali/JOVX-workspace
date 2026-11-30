package com.jovx.api.membership.repository;

import com.jovx.api.membership.model.MembershipModels.FamilyAccount;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

/** The family accounts of card holders (V27). Names, phones and PINs belong to security::api. */
@Repository
@Profile("local-postgres")
public class FamilyAccountRepository {
  private static final String COLUMNS = "account_id,holder_account_id,request_id,created_at,removed_at";
  private final JdbcTemplate jdbc;

  public FamilyAccountRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /** The accounts that take a slot of the holder's plan now, oldest first. */
  public List<FamilyAccount> current(UUID holder) {
    return jdbc.query("SELECT " + COLUMNS + " FROM family_accounts WHERE holder_account_id=? AND removed_at IS NULL"
        + " ORDER BY created_at,account_id", ROW, holder.toString());
  }

  /** Removed or not. */
  public Optional<FamilyAccount> find(UUID account) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM family_accounts WHERE account_id=?", ROW, account.toString()));
  }

  /** Removed or not: what an earlier request with this id created. */
  public Optional<FamilyAccount> byRequest(UUID holder, UUID request) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM family_accounts WHERE holder_account_id=? AND request_id=?",
        ROW, holder.toString(), request.toString()));
  }

  /** The holder of a family account that has not been removed and whose holder's membership is not deleted. */
  public Optional<UUID> currentHolder(UUID account) {
    return first(jdbc.query("SELECT f.holder_account_id FROM family_accounts f"
            + " JOIN members m ON m.account_id=f.holder_account_id"
            + " WHERE f.account_id=? AND f.removed_at IS NULL AND m.deleted_at IS NULL",
        (r, i) -> uuid(r, 1), account.toString()));
  }

  /**
   * True while the account is a family account of this holder, and then its removal waits until the
   * caller's transaction ends.
   */
  public boolean holdCurrent(UUID account, UUID holder) {
    return !jdbc.queryForList("SELECT account_id FROM family_accounts WHERE account_id=? AND holder_account_id=?"
        + " AND removed_at IS NULL FOR SHARE", String.class, account.toString(), holder.toString()).isEmpty();
  }

  public void insert(FamilyAccount account) {
    jdbc.update("INSERT INTO family_accounts(account_id,holder_account_id,request_id,created_at) VALUES (?,?,?,?)",
        account.accountId().toString(), account.holder().toString(), account.requestId().toString(),
        Timestamp.from(account.createdAt()));
  }

  public void markRemoved(UUID account, Instant now) {
    if (jdbc.update("UPDATE family_accounts SET removed_at=? WHERE account_id=? AND removed_at IS NULL",
        Timestamp.from(now), account.toString()) != 1)
      throw new IllegalStateException("Family account was not removed");
  }

  private static final RowMapper<FamilyAccount> ROW = (r, i) -> new FamilyAccount(uuid(r, 1), uuid(r, 2), uuid(r, 3),
      r.getTimestamp(4).toInstant(), r.getTimestamp(5) == null ? null : r.getTimestamp(5).toInstant());

  private static UUID uuid(ResultSet r, int i) throws SQLException {
    return UUID.fromString(r.getString(i).strip());
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
