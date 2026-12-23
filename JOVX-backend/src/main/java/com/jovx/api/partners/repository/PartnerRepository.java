package com.jovx.api.partners.repository;

import com.jovx.api.partners.model.PartnerModels.*;
import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowCallbackHandler;
import org.springframework.stereotype.Repository;

/** Partner-owned tables only: owners, stores, store hours, employees and their stores, events. */
@Repository
@Profile("local-postgres")
public final class PartnerRepository {
  private static final String REFERENCE_KEY =
      "lower(btrim(regexp_replace(name, '[[:space:]]+', ' ', 'g')))";
  private static final String STORE_DETAIL =
      "SELECT s.id,s.name,s.category_id,k.name,s.city_id,c.name,s.address_id,a.name,"
          + "s.address_details,s.contact_phone,s.latitude,s.longitude,s.description,s.logo_key,"
          + "s.pending_logo_key,s.logo_review_status,s.logo_review_reason,s.instagram_url,s.facebook_url,"
          + "s.website_url,s.status FROM partner_stores s JOIN categories k ON k.id=s.category_id"
          + " JOIN cities c ON c.id=s.city_id JOIN addresses a ON a.id=s.address_id ";
  /**
   * The public directory's store read, up to and including the visibility rule: an active store of an active partner.
   * Shared by the list read and the one-store read so the two can never disagree on what is visible.
   */
  private static final String DIRECTORY_SELECT =
      "SELECT s.id,s.partner_id,s.name,s.category_id,k.name,p.minimum_discount_percent,"
          + "p.tier,p.tier_until,p.tier_since,s.contact_phone,s.city_id,c.name,a.name,"
          + "s.address_details,s.latitude,s.longitude,s.description,p.contact_phone,s.logo_key,s.instagram_url,"
          + "s.facebook_url,s.website_url FROM partner_stores s"
          + " JOIN partner_owners p ON p.id=s.partner_id JOIN categories k ON k.id=s.category_id"
          + " JOIN cities c ON c.id=s.city_id JOIN addresses a ON a.id=s.address_id"
          + " WHERE s.status='ACTIVE' AND p.status='ACTIVE'";
  private final JdbcTemplate jdbc;

  public PartnerRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- reference checks ----

  public boolean categoryExists(UUID category) {
    return count("SELECT COUNT(*) FROM categories WHERE id=?", category) == 1;
  }

  /**
   * A category a store may be put in: it exists and is not hidden (owner decision 2026-12-04: a hidden category
   * disappears from the choice; stores already in it stay).
   */
  public boolean categoryChoosable(UUID category) {
    return count("SELECT COUNT(*) FROM categories WHERE id=? AND NOT hidden", category) == 1;
  }

  /** The category the store is in now. */
  public Optional<UUID> storeCategory(UUID store) {
    return jdbc
        .queryForList("SELECT category_id FROM partner_stores WHERE id=?", String.class, store.toString())
        .stream()
        .findFirst()
        .map(UUID::fromString);
  }

  public boolean addressBelongsToCity(UUID address, UUID city) {
    return count("SELECT COUNT(*) FROM addresses WHERE id=? AND city_id=?", address, city) == 1;
  }

  // ---- owners ----

  /** {@code contactPhone} is the partner's own contact phone, already normalized to E.164, or null. */
  public void insertOwner(UUID id, UUID account, BigDecimal minimum, String contactPhone) {
    jdbc.update(
        "INSERT INTO partner_owners(id,account_id,minimum_discount_percent,status,contact_phone) VALUES"
            + " (?,?,?,'PENDING',?)",
        id.toString(),
        account.toString(),
        minimum,
        contactPhone);
  }

  /** Sets or clears (null) the partner's own contact phone, already normalized to E.164. */
  public void setContactPhone(UUID partner, String contactPhone) {
    jdbc.update("UPDATE partner_owners SET contact_phone=? WHERE id=?", contactPhone, partner.toString());
  }

  private Optional<Owner> owner(String predicate, UUID id, boolean lock) {
    return jdbc
        .query(
            "SELECT id,account_id,status,minimum_discount_percent,tier,tier_until,tier_since,contact_phone"
                + " FROM partner_owners WHERE "
                + predicate
                + (lock ? " FOR UPDATE" : ""),
            (r, i) ->
                new Owner(
                    UUID.fromString(r.getString(1)),
                    UUID.fromString(r.getString(2)),
                    r.getString(3),
                    r.getBigDecimal(4),
                    r.getString(5),
                    r.getObject(6, java.time.LocalDate.class),
                    r.getTimestamp(7) == null ? null : r.getTimestamp(7).toInstant(),
                    r.getString(8)),
            id.toString())
        .stream()
        .findFirst();
  }

  public Optional<Owner> findOwner(UUID id) {
    return owner("id=?", id, false);
  }

  public Optional<Owner> lockOwner(UUID id) {
    return owner("id=?", id, true);
  }

  public Optional<Owner> activeOwner(UUID account, boolean lock) {
    return owner("account_id=? AND status='ACTIVE'", account, lock);
  }

  /** Activates the partner and every store still pending with it. */
  public void activateRegistration(UUID partner) {
    jdbc.update("UPDATE partner_owners SET status='ACTIVE' WHERE id=?", partner.toString());
    jdbc.update(
        "UPDATE partner_stores SET status='ACTIVE' WHERE partner_id=? AND status='PENDING'",
        partner.toString());
  }

  public void updateDiscount(UUID partner, BigDecimal minimum) {
    jdbc.update(
        "UPDATE partner_owners SET minimum_discount_percent=? WHERE id=?",
        minimum,
        partner.toString());
  }

  /**
   * Sets the tier, or clears it (all three null). The caller holds the row lock ({@link #lockOwner}).
   */
  public void setTier(UUID partner, String tier, java.time.LocalDate until, Instant since) {
    jdbc.update(
        "UPDATE partner_owners SET tier=?,tier_until=?,tier_since=? WHERE id=?",
        tier,
        until,
        since == null ? null : Timestamp.from(since),
        partner.toString());
  }

  /**
   * One row of the tier history. A null tier records "made regular"; oldTier and oldUntil are what was in force
   * just before (null: regular).
   */
  public void insertTierChange(
      UUID partner, String tier, java.time.LocalDate until, String oldTier, java.time.LocalDate oldUntil,
      UUID actor, Instant now) {
    jdbc.update(
        "INSERT INTO partner_tier_changes(id,partner_id,tier,tier_until,old_tier,old_until,actor_id,created_at)"
            + " VALUES (?,?,?,?,?,?,?,?)",
        UUID.randomUUID().toString(),
        partner.toString(),
        tier,
        until,
        oldTier,
        oldUntil,
        actor.toString(),
        Timestamp.from(now));
  }

  /**
   * One page of partners with store names and store count in a single query. With a search text,
   * matches a store name or one of the given owner accounts.
   */
  public List<OwnerListing> ownerPage(
      String search, Collection<UUID> matchingAccounts, String status, int offset, int limit) {
    return ownerPage(search, matchingAccounts, status, null, offset, limit);
  }

  /**
   * As above; {@code logoReview} (NONE, PENDING, APPROVED or REJECTED) keeps only the partners with at least one store
   * in that logo review state, so administration finds the logos waiting for it with PENDING.
   */
  public List<OwnerListing> ownerPage(
      String search, Collection<UUID> matchingAccounts, String status, String logoReview, int offset, int limit) {
    var sql =
        new StringBuilder(
            "SELECT p.id,p.account_id,p.status,p.minimum_discount_percent,"
                + " (SELECT array_agg(s.name ORDER BY s.name) FROM partner_stores s"
                + " WHERE s.partner_id=p.id),"
                + " (SELECT COUNT(*) FROM partner_stores s WHERE s.partner_id=p.id),"
                + " (SELECT min(s.name) FROM partner_stores s WHERE s.partner_id=p.id) AS"
                + " sort_name,p.tier,p.tier_until,p.tier_since,p.contact_phone FROM partner_owners p");
    var args = new ArrayList<Object>();
    var where = new ArrayList<String>();
    if (status != null) {
      where.add("p.status=?");
      args.add(status);
    }
    if (logoReview != null) {
      where.add("EXISTS (SELECT 1 FROM partner_stores s WHERE s.partner_id=p.id AND s.logo_review_status=?)");
      args.add(logoReview);
    }
    if (search != null) {
      var match = new StringBuilder();
      match.append(
          "(EXISTS (SELECT 1 FROM partner_stores s WHERE s.partner_id=p.id AND"
              + " lower(s.name) LIKE ? ESCAPE '\\')");
      args.add(
          "%"
              + search.toLowerCase(Locale.ROOT)
                  .replace("\\", "\\\\")
                  .replace("%", "\\%")
                  .replace("_", "\\_")
              + "%");
      if (!matchingAccounts.isEmpty()) {
        match
            .append(" OR p.account_id IN (")
            .append(String.join(",", Collections.nCopies(matchingAccounts.size(), "?")))
            .append(")");
        matchingAccounts.forEach(a -> args.add(a.toString()));
      }
      match.append(")");
      where.add(match.toString());
    }
    if (!where.isEmpty()) sql.append(" WHERE ").append(String.join(" AND ", where));
    sql.append(" ORDER BY sort_name NULLS LAST, p.id OFFSET ? LIMIT ?");
    args.add(Math.max(0, offset));
    args.add(Math.max(1, Math.min(limit, 100)));
    return jdbc.query(
        sql.toString(),
        (r, i) -> {
          var names = r.getArray(5);
          return new OwnerListing(
              UUID.fromString(r.getString(1)),
              UUID.fromString(r.getString(2)),
              r.getString(3),
              r.getBigDecimal(4),
              names == null ? List.of() : List.of((String[]) names.getArray()),
              r.getInt(6),
              r.getString(8),
              r.getObject(9, java.time.LocalDate.class),
              r.getTimestamp(10) == null ? null : r.getTimestamp(10).toInstant(),
              r.getString(11));
        },
        args.toArray());
  }

  // ---- stores ----

  public void insertStore(UUID id, UUID partner, StoreData d, String status, Instant now) {
    jdbc.update(
        "INSERT INTO partner_stores(id,partner_id,name,category_id,city_id,address_id,"
            + "address_details,contact_phone,latitude,longitude,description,instagram_url,facebook_url,website_url,"
            + "status,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,NULLIF(?,''),NULLIF(?,''),NULLIF(?,''),?,?)",
        id.toString(),
        partner.toString(),
        d.name(),
        d.categoryId().toString(),
        d.cityId().toString(),
        d.addressId().toString(),
        d.addressDetails(),
        d.contactPhone(),
        d.latitude(),
        d.longitude(),
        d.description(),
        d.instagramUrl(),
        d.facebookUrl(),
        d.websiteUrl(),
        status,
        Timestamp.from(now));
  }

  public void updateStore(UUID id, StoreData d) {
    jdbc.update(
        "UPDATE partner_stores SET name=?,category_id=?,city_id=?,address_id=?,address_details=?,"
            + "contact_phone=?,latitude=?,longitude=?,description=?,"
            // A link that was not sent (null) stays; an empty one clears it.
            + "instagram_url=CASE WHEN ?::text IS NULL THEN instagram_url ELSE NULLIF(?::text,'') END,"
            + "facebook_url=CASE WHEN ?::text IS NULL THEN facebook_url ELSE NULLIF(?::text,'') END,"
            + "website_url=CASE WHEN ?::text IS NULL THEN website_url ELSE NULLIF(?::text,'') END WHERE id=?",
        d.name(),
        d.categoryId().toString(),
        d.cityId().toString(),
        d.addressId().toString(),
        d.addressDetails(),
        d.contactPhone(),
        d.latitude(),
        d.longitude(),
        d.description(),
        d.instagramUrl(),
        d.instagramUrl(),
        d.facebookUrl(),
        d.facebookUrl(),
        d.websiteUrl(),
        d.websiteUrl(),
        id.toString());
  }

  public int storeCount(UUID partner) {
    return count("SELECT COUNT(*) FROM partner_stores WHERE partner_id=?", partner);
  }

  /** Locks the store only when it belongs to the partner; returns its status. */
  public Optional<String> lockStore(UUID store, UUID partner) {
    return jdbc
        .queryForList(
            "SELECT status FROM partner_stores WHERE id=? AND partner_id=? FOR UPDATE",
            String.class,
            store.toString(),
            partner.toString())
        .stream()
        .findFirst();
  }

  // ---- store logos (owner decision 2026-12-23: a new logo is public only after administration approves it) ----

  /** Locks the store and reads its logo state; with {@code partner} only when the store belongs to that partner. */
  public Optional<StoreLogoState> lockStoreLogo(UUID store, UUID partner) {
    return jdbc.query(
            "SELECT logo_key,pending_logo_key,logo_review_status,logo_review_reason,name,status FROM partner_stores"
                + " WHERE id=?" + (partner == null ? "" : " AND partner_id=?") + " FOR UPDATE",
            (r, i) -> new StoreLogoState(r.getString(1), r.getString(2), r.getString(3), r.getString(4),
                r.getString(5), r.getString(6)),
            partner == null ? new Object[] {store.toString()} : new Object[] {store.toString(), partner.toString()})
        .stream().findFirst();
  }

  /** The new logo waits for administration; a refusal note is cleared. The approved logo is not touched. */
  public void submitLogo(UUID store, String pendingKey, Instant now) {
    jdbc.update("UPDATE partner_stores SET pending_logo_key=?,logo_review_status='PENDING',logo_review_reason=NULL,"
        + "logo_submitted_at=? WHERE id=?", pendingKey, Timestamp.from(now), store.toString());
  }

  /** Writes the whole logo state (the service has decided it under the row lock). */
  public void setLogoState(UUID store, String logoKey, String pendingKey, String status, String reason, Instant now) {
    jdbc.update("UPDATE partner_stores SET logo_key=?,pending_logo_key=?,logo_review_status=?,logo_review_reason=?,"
            + "logo_reviewed_at=? WHERE id=?", logoKey, pendingKey, status, reason, Timestamp.from(now),
        store.toString());
  }

  public void setStoreStatus(UUID id, String status) {
    jdbc.update("UPDATE partner_stores SET status=? WHERE id=?", status, id.toString());
  }

  public void replaceHours(UUID store, List<StoreHours> week) {
    jdbc.update("DELETE FROM partner_store_hours WHERE store_id=?", store.toString());
    for (var day : week)
      jdbc.update(
          "INSERT INTO partner_store_hours(store_id,weekday,closed,opens_at,closes_at)"
              + " VALUES (?,?,?,?,?)",
          store.toString(),
          day.weekday(),
          day.closed(),
          day.opensAt() == null ? null : Time.valueOf(day.opensAt()),
          day.closesAt() == null ? null : Time.valueOf(day.closesAt()));
  }

  /** Active stores of a partner, for employee assignment. */
  public List<StoreRef> activeStores(UUID partner) {
    return jdbc.query(
        "SELECT id,name FROM partner_stores WHERE partner_id=? AND status='ACTIVE'"
            + " ORDER BY name,id",
        (r, i) -> new StoreRef(UUID.fromString(r.getString(1)), r.getString(2)),
        partner.toString());
  }

  /** Every store of one partner, any status, with reference names and weekly hours. */
  public List<StoreDetail> storeDetails(UUID partner) {
    var hours = hoursOf("SELECT h.store_id,h.weekday,h.closed,h.opens_at,h.closes_at FROM"
        + " partner_store_hours h JOIN partner_stores s ON s.id=h.store_id WHERE s.partner_id=?",
        partner.toString());
    return jdbc.query(
        STORE_DETAIL + "WHERE s.partner_id=? ORDER BY s.name,s.id",
        (r, i) -> detail(r, hours),
        partner.toString());
  }

  /**
   * Guest directory: active stores of active partners. city null = every city; otherwise only
   * stores located in that city. Two queries in total (stores, then all their hours).
   */
  public List<PublicStore> publicDirectory(UUID city) {
    String filter = city == null ? "" : " AND s.city_id=?";
    Object[] args = city == null ? new Object[0] : new Object[] {city.toString()};
    var hours = hoursOf("SELECT h.store_id,h.weekday,h.closed,h.opens_at,h.closes_at FROM"
        + " partner_store_hours h JOIN partner_stores s ON s.id=h.store_id JOIN partner_owners p"
        + " ON p.id=s.partner_id WHERE s.status='ACTIVE' AND p.status='ACTIVE'" + filter, args);
    return jdbc.query(
        "SELECT s.id,s.name,k.name,p.minimum_discount_percent,s.contact_phone,s.city_id,c.name,"
            + "a.name,s.address_details,s.latitude,s.longitude,s.description,s.logo_key,s.instagram_url,s.facebook_url,"
            + "s.website_url FROM partner_stores s"
            + " JOIN partner_owners p ON p.id=s.partner_id JOIN categories k ON k.id=s.category_id"
            + " JOIN cities c ON c.id=s.city_id JOIN addresses a ON a.id=s.address_id"
            + " WHERE s.status='ACTIVE' AND p.status='ACTIVE'" + filter + " ORDER BY k.name,s.name,s.id",
        (r, i) -> {
          var id = UUID.fromString(r.getString(1));
          return new PublicStore(id, r.getString(2), r.getString(3), r.getBigDecimal(4),
              r.getString(5), UUID.fromString(r.getString(6)), r.getString(7), r.getString(8),
              r.getString(9), r.getBigDecimal(10), r.getBigDecimal(11), r.getString(12),
              hours.getOrDefault(id, List.of()), r.getString(13), r.getString(14), r.getString(15), r.getString(16));
        },
        args);
  }

  /**
   * Active stores of active partners for the public stores list, unordered and unpaged: the order depends on the
   * tier in force today and on the day, which are rules, not SQL. Text matches the store name or its category
   * name (Arabic normalized, {@code jovx_ar_norm}), or any store in {@code sellingText} (stores selling a product
   * that matches the same text); pass the text as typed. Every row carries the stored tier columns; the caller applies the expiry.
   */
  public List<DirectoryRow> directoryRows(
      String text, UUID city, UUID category, Collection<UUID> sellingText) {
    var sql = new StringBuilder(DIRECTORY_SELECT);
    var args = new ArrayList<Object>();
    if (city != null) {
      sql.append(" AND s.city_id=?");
      args.add(city.toString());
    }
    if (category != null) {
      sql.append(" AND s.category_id=?");
      args.add(category.toString());
    }
    if (text != null && !text.isEmpty()) {
      // The text is escaped here and normalized by the database, with the same function the catalog search uses.
      String escaped = text.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
      // A text that normalizes to nothing (only tatweel or diacritics) filters nothing, like the catalog search.
      sql.append(
          " AND (jovx_ar_norm(?) = '' OR jovx_ar_norm(s.name) LIKE '%' || jovx_ar_norm(?) || '%'"
              + " OR jovx_ar_norm(k.name) LIKE '%' || jovx_ar_norm(?) || '%'");
      args.add(escaped);
      args.add(escaped);
      args.add(escaped);
      if (!sellingText.isEmpty()) {
        sql.append(" OR s.id::text = ANY(?::text[])");
        args.add(sellingText.stream().map(UUID::toString).toArray(String[]::new));
      }
      sql.append(")");
    }
    return jdbc.query(sql.toString(), PartnerRepository::mapDirectoryRow, args.toArray());
  }

  /**
   * One store as {@link #directoryRows} reads it, with the same columns and the same visibility (active store of an
   * active partner); empty for an unknown id and for a store the list never shows.
   */
  public Optional<DirectoryRow> directoryRow(UUID store) {
    return jdbc.query(DIRECTORY_SELECT + " AND s.id=?", PartnerRepository::mapDirectoryRow, store.toString())
        .stream()
        .findFirst();
  }

  private static DirectoryRow mapDirectoryRow(ResultSet r, int row) throws SQLException {
    return new DirectoryRow(
        UUID.fromString(r.getString(1).strip()),
        UUID.fromString(r.getString(2).strip()),
        r.getString(3),
        UUID.fromString(r.getString(4).strip()),
        r.getString(5),
        r.getBigDecimal(6),
        r.getString(7),
        r.getObject(8, java.time.LocalDate.class),
        r.getTimestamp(9) == null ? null : r.getTimestamp(9).toInstant(),
        r.getString(10),
        UUID.fromString(r.getString(11).strip()),
        r.getString(12),
        r.getString(13),
        r.getString(14),
        r.getBigDecimal(15),
        r.getBigDecimal(16),
        r.getString(17),
        r.getString(18),
        r.getString(19),
        r.getString(20),
        r.getString(21),
        r.getString(22));
  }

  /** Weekly hours of the given stores, in one query. */
  public Map<UUID, List<StoreHours>> hoursOf(Collection<UUID> stores) {
    if (stores.isEmpty()) return Map.of();
    return hoursOf(
        "SELECT h.store_id,h.weekday,h.closed,h.opens_at,h.closes_at FROM partner_store_hours h"
            + " WHERE h.store_id::text = ANY(?::text[])",
        (Object) stores.stream().map(UUID::toString).toArray(String[]::new));
  }

  private Map<UUID, List<StoreHours>> hoursOf(String sql, Object... args) {
    var result = new HashMap<UUID, List<StoreHours>>();
    jdbc.query(sql + " ORDER BY h.weekday", (RowCallbackHandler) r -> {
      Time opens = r.getTime(4), closes = r.getTime(5);
      result.computeIfAbsent(UUID.fromString(r.getString(1)), k -> new ArrayList<>())
          .add(new StoreHours(r.getInt(2), r.getBoolean(3),
              opens == null ? null : opens.toLocalTime(), closes == null ? null : closes.toLocalTime()));
    }, args);
    return result;
  }

  private static StoreDetail detail(ResultSet r, Map<UUID, List<StoreHours>> hours)
      throws SQLException {
    var id = UUID.fromString(r.getString(1));
    return new StoreDetail(
        id,
        r.getString(2),
        UUID.fromString(r.getString(3)),
        r.getString(4),
        UUID.fromString(r.getString(5)),
        r.getString(6),
        UUID.fromString(r.getString(7)),
        r.getString(8),
        r.getString(9),
        r.getString(10),
        r.getBigDecimal(11),
        r.getBigDecimal(12),
        r.getString(13),
        r.getString(14),
        r.getString(15),
        r.getString(16),
        r.getString(17),
        r.getString(18),
        r.getString(19),
        r.getString(20),
        r.getString(21),
        hours.getOrDefault(id, List.of()));
  }

  // ---- reference lists ----

  public List<Reference> cities() {
    return jdbc.query(
        "SELECT id,name FROM cities ORDER BY name,id",
        (r, i) -> new Reference(UUID.fromString(r.getString(1)), r.getString(2)));
  }

  public List<Address> addresses() {
    return jdbc.query(
        "SELECT id,city_id,name FROM addresses ORDER BY name,id",
        (r, i) ->
            new Address(
                UUID.fromString(r.getString(1)), UUID.fromString(r.getString(2)), r.getString(3)));
  }

  public List<Reference> categories() {
    return jdbc.query(
        // Hidden categories are not offered when creating or editing a store.
        "SELECT id,name FROM categories WHERE NOT hidden ORDER BY name,id",
        (r, i) -> new Reference(UUID.fromString(r.getString(1)), r.getString(2)));
  }

  public Reference saveCity(String name) {
    return saveReference("cities", name);
  }

  private Reference saveReference(String table, String name) {
    // Table is supplied only by the fixed method above, never by a request.
    jdbc.update(
        "INSERT INTO " + table + "(id,name) VALUES (?,?) ON CONFLICT DO NOTHING",
        UUID.randomUUID().toString(),
        name);
    // A separate READ COMMITTED statement sees a concurrent winner after INSERT waited.
    return jdbc.queryForObject(
        "SELECT id,name FROM " + table + " WHERE " + REFERENCE_KEY + "=lower(?)",
        (r, i) -> new Reference(UUID.fromString(r.getString(1)), r.getString(2)),
        name);
  }

  public boolean lockCity(UUID city) {
    return !jdbc.queryForList("SELECT id FROM cities WHERE id=? FOR KEY SHARE", city.toString())
        .isEmpty();
  }

  public Address saveAddress(UUID city, String name) {
    jdbc.update(
        "INSERT INTO addresses(id,city_id,name) VALUES (?,?,?) ON CONFLICT DO NOTHING",
        UUID.randomUUID().toString(),
        city.toString(),
        name);
    return jdbc.queryForObject(
        "SELECT id,city_id,name FROM addresses WHERE city_id=? AND " + REFERENCE_KEY + "=lower(?)",
        (r, i) ->
            new Address(
                UUID.fromString(r.getString(1)), UUID.fromString(r.getString(2)), r.getString(3)),
        city.toString(),
        name);
  }

  // ---- employees ----

  /** Locks an ACTIVE store of the given partner (employee assignment target). */
  public boolean lockActiveStore(UUID store, UUID owner) {
    return !jdbc.queryForList(
            "SELECT id FROM partner_stores WHERE id=? AND partner_id=? AND status='ACTIVE'"
                + " FOR UPDATE",
            store.toString(),
            owner.toString())
        .isEmpty();
  }

  public void insertEmployee(UUID user, UUID owner) {
    jdbc.update(
        "INSERT INTO partner_employees(user_id,related_entity,related_id) VALUES (?,'PARTNER',?)",
        user.toString(),
        owner.toString());
  }

  public void assignStore(UUID employee, UUID store) {
    jdbc.update(
        "INSERT INTO partner_employee_stores(user_id,store_id) VALUES (?,?)",
        employee.toString(),
        store.toString());
  }

  public void clearStores(UUID employee) {
    jdbc.update("DELETE FROM partner_employee_stores WHERE user_id=?", employee.toString());
  }

  public boolean lockEmployee(UUID employee, UUID owner) {
    return !jdbc.queryForList(
            "SELECT user_id FROM partner_employees WHERE user_id=? AND related_id=? FOR UPDATE",
            employee.toString(),
            owner.toString())
        .isEmpty();
  }

  /** Last suspension/termination note, for the administration detail page. */
  public Optional<Map.Entry<String, Instant>> statusNote(UUID partner) {
    return jdbc.query("SELECT status_reason,status_changed_at FROM partner_owners WHERE id=?",
            (r, i) -> r.getTimestamp(2) == null ? null
                : Map.entry(r.getString(1) == null ? "" : r.getString(1), r.getTimestamp(2).toInstant()),
            partner.toString())
        .stream().filter(Objects::nonNull).findFirst();
  }

  public void setOwnerStatus(UUID partner, String status, String reason, UUID actor, Instant now) {
    jdbc.update("UPDATE partner_owners SET status=?,status_reason=?,status_changed_at=?,status_changed_by=? WHERE id=?",
        status, reason, Timestamp.from(now), actor.toString(), partner.toString());
  }

  /** user id → administration's reason, for employees suspended by administration. */
  public Map<UUID, String> adminSuspended(UUID owner) {
    var result = new HashMap<UUID, String>();
    jdbc.query("SELECT user_id,admin_suspension_reason FROM partner_employees WHERE related_id=? AND admin_suspended_at IS NOT NULL",
        (RowCallbackHandler) r -> result.put(UUID.fromString(r.getString(1).strip()),
            r.getString(2) == null ? "" : r.getString(2)),
        owner.toString());
    return result;
  }

  public boolean isAdminSuspended(UUID employee) {
    return exists("SELECT EXISTS(SELECT 1 FROM partner_employees WHERE user_id=? AND admin_suspended_at IS NOT NULL)",
        employee);
  }

  public void setAdminSuspension(UUID employee, UUID actor, String reason, Instant now) {
    jdbc.update("UPDATE partner_employees SET admin_suspended_at=?,admin_suspended_by=?,admin_suspension_reason=? WHERE user_id=?",
        now == null ? null : Timestamp.from(now), actor == null ? null : actor.toString(), reason, employee.toString());
  }

  public List<EmployeeAssignment> employees(UUID owner) {
    var stores = new LinkedHashMap<UUID, Set<UUID>>();
    jdbc.query(
        "SELECT x.user_id,es.store_id FROM partner_employees x LEFT JOIN"
            + " partner_employee_stores es ON es.user_id=x.user_id WHERE x.related_id=? ORDER"
            + " BY x.user_id",
        (RowCallbackHandler)
            r -> {
              var set =
                  stores.computeIfAbsent(UUID.fromString(r.getString(1)), k -> new LinkedHashSet<>());
              if (r.getString(2) != null) set.add(UUID.fromString(r.getString(2)));
            },
        owner.toString());
    return stores.entrySet().stream()
        .map(e -> new EmployeeAssignment(e.getKey(), Set.copyOf(e.getValue())))
        .toList();
  }

  public void audit(UUID partner, UUID actor, String action, Instant now) {
    jdbc.update(
        "INSERT INTO partner_events(id,partner_id,actor_id,action,created_at) VALUES (?,?,?,?,?)",
        UUID.randomUUID().toString(),
        partner.toString(),
        actor.toString(),
        action,
        Timestamp.from(now));
  }

  // ---- login eligibility ----

  /** An employee works only while its partner is active and it has an active assigned store. */
  public boolean employeeCanLogin(UUID account) {
    return exists(
        "SELECT EXISTS(SELECT 1 FROM partner_employees x JOIN partner_owners p ON p.id=x.related_id"
            + " JOIN partner_employee_stores es ON es.user_id=x.user_id JOIN partner_stores s ON"
            + " s.id=es.store_id AND s.partner_id=p.id WHERE x.user_id=? AND p.status='ACTIVE' AND"
            + " s.status='ACTIVE')",
        account);
  }

  /**
   * An active partner may log in even when all its stores are suspended, so it can manage them
   * (user decision 2026-11-19); selling needs an active store.
   */
  public boolean ownerCanLogin(UUID account) {
    return exists(
        "SELECT EXISTS(SELECT 1 FROM partner_owners WHERE account_id=? AND status='ACTIVE')",
        account);
  }

  public boolean hasOwnerAccount(UUID account) {
    return exists("SELECT EXISTS(SELECT 1 FROM partner_owners WHERE account_id=?)", account);
  }

  public boolean hasEmployeeAccount(UUID account) {
    return exists("SELECT EXISTS(SELECT 1 FROM partner_employees WHERE user_id=?)", account);
  }

  private boolean exists(String sql, UUID id) {
    return Boolean.TRUE.equals(jdbc.queryForObject(sql, Boolean.class, id.toString()));
  }

  private int count(String sql, UUID... ids) {
    return jdbc.queryForObject(
        sql,
        Integer.class,
        (Object[]) Arrays.stream(ids).map(UUID::toString).toArray(String[]::new));
  }
}
