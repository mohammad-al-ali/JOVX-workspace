package com.jovx.api.partners.repository;

import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerLookup.StoreRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.model.PartnerTiers;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** Read-only partner facts behind partners::api. Module-owned tables only. */
@Repository
@Profile("local-postgres")
public final class PartnerLookupRepository {
  // Every partner is registered with at least one store; its name is the store names joined.
  private static final String SELECT =
      "SELECT p.id,p.status,COALESCE((SELECT string_agg(s.name,'، ' ORDER BY s.name)"
          + " FROM partner_stores s WHERE s.partner_id=p.id),''),p.minimum_discount_percent,p.tier,p.tier_until"
          + " FROM partner_owners p ";
  private static final String STORE = "SELECT id,partner_id,name,status FROM partner_stores ";
  private final JdbcTemplate jdbc;

  public PartnerLookupRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  public Optional<PartnerRef> ownedBy(UUID account, LocalDate today) {
    return one(SELECT + "WHERE p.account_id=?", account, today);
  }

  public Optional<PartnerRef> employerOf(UUID employee, LocalDate today) {
    return one(SELECT + "JOIN partner_employees x ON x.related_id=p.id WHERE x.user_id=?", employee, today);
  }

  public Optional<PartnerRef> byId(UUID partner, LocalDate today) {
    return one(SELECT + "WHERE p.id=?", partner, today);
  }

  public List<PartnerRef> all(LocalDate today) {
    return jdbc.query(SELECT + "ORDER BY 3", (r, i) -> ref(r, today));
  }

  public Optional<StoreRef> store(UUID store) {
    return jdbc.query(STORE + "WHERE id=?", (r, i) -> storeRef(r), store.toString()).stream().findFirst();
  }

  public List<StoreRef> stores(UUID partner) {
    return jdbc.query(STORE + "WHERE partner_id=? ORDER BY name,id", (r, i) -> storeRef(r), partner.toString());
  }

  public Optional<UUID> ownerAccount(UUID partner) {
    return jdbc.queryForList("SELECT account_id FROM partner_owners WHERE id=?", String.class, partner.toString())
        .stream().findFirst().map(v -> UUID.fromString(v.strip()));
  }

  public List<ListedStore> listedStores(LocalDate today) {
    return jdbc.query(
        "SELECT s.id,s.partner_id,s.name,s.city_id,c.name,p.minimum_discount_percent,p.tier,p.tier_until"
            + " FROM partner_stores s"
            + " JOIN partner_owners p ON p.id=s.partner_id JOIN cities c ON c.id=s.city_id"
            + " WHERE s.status='ACTIVE' AND p.status='ACTIVE' ORDER BY s.name,s.id",
        (r, i) -> new ListedStore(UUID.fromString(r.getString(1).strip()), UUID.fromString(r.getString(2).strip()),
            r.getString(3), UUID.fromString(r.getString(4).strip()), r.getString(5), r.getBigDecimal(6),
            tier(r, 7, today)));
  }

  public Set<UUID> employeeStores(UUID employee) {
    return new HashSet<>(jdbc.query("SELECT store_id FROM partner_employee_stores WHERE user_id=?",
        (r, i) -> UUID.fromString(r.getString(1).strip()), employee.toString()));
  }

  private Optional<PartnerRef> one(String sql, UUID id, LocalDate today) {
    return jdbc.query(sql, (r, i) -> ref(r, today), id.toString()).stream().findFirst();
  }

  private static PartnerRef ref(ResultSet r, LocalDate today) throws SQLException {
    var tier = tier(r, 5, today);
    return new PartnerRef(UUID.fromString(r.getString(1).strip()), r.getString(2), r.getString(3), r.getBigDecimal(4),
        tier, tier.featured() ? r.getDate(6).toLocalDate() : null);
  }

  /** The tier columns at {@code column} (tier) and the next (last day), with the expiry applied. */
  private static PartnerTier tier(ResultSet r, int column, LocalDate today) throws SQLException {
    var until = r.getDate(column + 1);
    return PartnerTiers.effective(r.getString(column), until == null ? null : until.toLocalDate(), today);
  }

  private static StoreRef storeRef(ResultSet r) throws SQLException {
    return new StoreRef(UUID.fromString(r.getString(1).strip()), UUID.fromString(r.getString(2).strip()),
        r.getString(3), r.getString(4));
  }
}
