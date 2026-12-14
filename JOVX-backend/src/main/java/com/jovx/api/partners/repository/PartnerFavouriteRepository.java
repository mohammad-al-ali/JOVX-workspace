package com.jovx.api.partners.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** {@code partner_favourites} (V40): which partners an account marked. Module-owned table only. */
@Repository
@Profile("local-postgres")
public final class PartnerFavouriteRepository {
  private final JdbcTemplate jdbc;

  public PartnerFavouriteRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /** A partner members can see: active, with at least one active store (the stores list shows it). */
  public boolean listed(UUID partner) {
    return Boolean.TRUE.equals(jdbc.queryForObject(
        "SELECT EXISTS (SELECT 1 FROM partner_owners p JOIN partner_stores s ON s.partner_id=p.id"
            + " WHERE p.id=? AND p.status='ACTIVE' AND s.status='ACTIVE')", Boolean.class, partner.toString()));
  }

  /** Marks the partner for the account; marking it again changes nothing. */
  public void add(UUID account, UUID partner, Instant now) {
    jdbc.update("INSERT INTO partner_favourites(account_id,partner_id,created_at) VALUES (?,?,?) ON CONFLICT DO NOTHING",
        account.toString(), partner.toString(), Timestamp.from(now));
  }

  /** Removes the mark; a partner that is not marked, or does not exist, changes nothing. */
  public void remove(UUID account, UUID partner) {
    jdbc.update("DELETE FROM partner_favourites WHERE account_id=? AND partner_id=?", account.toString(),
        partner.toString());
  }

  /** Every partner the account marked, whatever its status; the stores list shows the active ones. */
  public Set<UUID> partnersOf(UUID account) {
    return new HashSet<>(jdbc.query("SELECT partner_id FROM partner_favourites WHERE account_id=?",
        (r, i) -> UUID.fromString(r.getString(1).strip()), account.toString()));
  }

  /** Every mark of the account, when the account is deleted or closed. */
  public void eraseAccount(UUID account) {
    jdbc.update("DELETE FROM partner_favourites WHERE account_id=?", account.toString());
  }
}
