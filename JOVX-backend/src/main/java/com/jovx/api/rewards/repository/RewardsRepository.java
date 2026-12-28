package com.jovx.api.rewards.repository;

import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.model.RewardRules;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/**
 * Points store tables only (V44). Every time is UTC; days are Damascus calendar days computed by the caller.
 *
 * <p><b>Lock order of the module.</b> Every flow takes the locks it needs in this order and never goes back up:
 * <ol>
 *   <li>The member's advisory lock {@code member-account:<id>} (membership module): taken shared by every writer for
 *       the member ({@code MemberRecords.hold}, {@code MemberScans.holdForSale}) and exclusive by the account deletion.
 *   <li>The member's {@code users} row: FOR UPDATE by the session check of the member's own commands
 *       ({@code ActorAccess.requireRole}), FOR KEY SHARE by {@code ErasedAccounts.erased} and by the notifier (which
 *       calls it), FOR NO KEY UPDATE by the deletion. Flows that act on a member but are not the member's own command
 *       (cancel, expire, remind, deliver) take it with {@code erased} before any row below, because the notice they
 *       raise at the end would otherwise take it after the product and wait for a reservation that holds it first.
 *   <li>The request advisory lock ({@link #lockRequest}).
 *   <li>The reservation row ({@link #lockReservation}, {@link #lockReady} in id order).
 *   <li>The product row ({@link #lockProduct}; several in id order).
 *   <li>The member's points account (points module, outside this class).
 * </ol>
 * The staff's own {@code users} row (the permission check) comes before all of these and is a different row from any
 * member's. A flow reads what it needs to know about the member (for a reservation: who the member is) without a lock,
 * takes the member-level locks, then locks the rows and re-checks the state under the lock.
 */
@Repository
@Profile("local-postgres")
public class RewardsRepository {
  private static final String PRODUCT_COLUMNS =
      "p.id,p.request_id,p.name,p.description,p.image_key,p.points_price,p.stock,p.pickup_place,p.pickup_months,"
          + "p.visibility,p.created_by,p.created_at,p.updated_at";
  private static final String RESERVATION_COLUMNS =
      "r.id,r.request_id,r.member_account_id,r.product_id,r.product_name,r.points_paid,r.pickup_place,"
          + "r.last_day,r.expires_at,r.status,r.created_at,r.reminder_sent_at,r.delivered_at,r.delivered_by,"
          + "r.delivery_method,r.delivery_scan_id,r.expired_at,r.cancelled_at,r.cancelled_by,r.cancel_reason";
  private final JdbcTemplate jdbc;

  public RewardsRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- products ----

  public void insertProduct(Product p) {
    jdbc.update(
        "INSERT INTO reward_products(id,request_id,name,description,image_key,points_price,stock,pickup_place,"
            + "pickup_months,visibility,created_by,created_at,updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)",
        p.id().toString(), p.requestId().toString(), p.name(), p.description(), p.imageKey(), p.pointsPrice(),
        p.stock(), p.pickupPlace(), p.pickupMonths(), p.visibility().name(), p.createdBy().toString(),
        ts(p.createdAt()), ts(p.updatedAt()));
  }

  public Optional<Product> productByRequest(UUID requestId) {
    return first(jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM reward_products p WHERE p.request_id=?",
        this::mapProduct, requestId.toString()));
  }

  public Optional<Product> product(UUID id) {
    return first(jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM reward_products p WHERE p.id=?", this::mapProduct,
        id.toString()));
  }

  /** Locks the product row for a change of its stock or fields; reads the row after the lock. */
  public Optional<Product> lockProduct(UUID id) {
    var locked = jdbc.queryForList("SELECT id FROM reward_products WHERE id=? FOR UPDATE", String.class, id.toString());
    return locked.isEmpty() ? Optional.empty() : product(id);
  }

  public void updateProduct(UUID id, ProductDraft d, Instant now) {
    jdbc.update("UPDATE reward_products SET name=?,description=?,points_price=?,stock=?,pickup_place=?,"
            + "pickup_months=?,updated_at=? WHERE id=?",
        d.name(), d.description(), d.pointsPrice(), d.stock(), d.pickupPlace(), d.pickupMonths(), ts(now),
        id.toString());
  }

  public void setVisibility(UUID id, Visibility visibility, Instant now) {
    jdbc.update("UPDATE reward_products SET visibility=?,updated_at=? WHERE id=?", visibility.name(), ts(now),
        id.toString());
  }

  public void setImage(UUID id, String key, Instant now) {
    jdbc.update("UPDATE reward_products SET image_key=?,updated_at=? WHERE id=?", key, ts(now), id.toString());
  }

  /** Takes one piece; the caller holds the product lock and has checked the stock. */
  public void takePiece(UUID id, Instant now) {
    jdbc.update("UPDATE reward_products SET stock=stock-1,updated_at=? WHERE id=? AND stock>0", ts(now), id.toString());
  }

  /** Returns one piece; the caller holds the product lock. */
  public void returnPiece(UUID id, Instant now) {
    jdbc.update("UPDATE reward_products SET stock=stock+1,updated_at=? WHERE id=?", ts(now), id.toString());
  }

  /** Newest first, hidden ones included; visibility is an optional filter. */
  /** [search] keeps the products whose name holds it, whatever the letter case; blank keeps all. */
  public ProductPage productPage(Visibility visibility, String search, int offset, int limit) {
    var where = new StringBuilder(" WHERE 1=1");
    var args = new ArrayList<Object>();
    if (visibility != null) {
      where.append(" AND p.visibility=?");
      args.add(visibility.name());
    }
    if (search != null && !search.isBlank()) {
      where.append(" AND p.name ILIKE ? ESCAPE '\\'");
      args.add("%" + search.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%");
    }
    Integer total = jdbc.queryForObject("SELECT count(*) FROM reward_products p" + where, Integer.class, args.toArray());
    args.add(limit);
    args.add(offset);
    var items = jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM reward_products p" + where
        + " ORDER BY p.created_at DESC,p.id LIMIT ? OFFSET ?", this::mapProduct, args.toArray());
    return new ProductPage(items, total == null ? 0 : total);
  }

  /** What members and guests see: published with at least one piece left, newest first. */
  public ProductPage publicPage(int offset, int limit) {
    String where = " WHERE p.visibility='PUBLISHED' AND p.stock>0";
    Integer total = jdbc.queryForObject("SELECT count(*) FROM reward_products p" + where, Integer.class);
    var items = jdbc.query("SELECT " + PRODUCT_COLUMNS + " FROM reward_products p" + where
        + " ORDER BY p.created_at DESC,p.id LIMIT ? OFFSET ?", this::mapProduct, limit, offset);
    return new ProductPage(items, total == null ? 0 : total);
  }

  // ---- reservations ----

  /** Serializes retries of one requestId, so two parallel submits cannot both reserve. */
  /** Points of READY reservations, per member account. */
  public java.util.Map<UUID, Long> readyPointsByMember() {
    var result = new java.util.HashMap<UUID, Long>();
    jdbc.query("SELECT member_account_id,SUM(points_paid) FROM reward_reservations WHERE status='READY' GROUP BY member_account_id",
        r -> { result.put(UUID.fromString(r.getString(1)), r.getLong(2)); });
    return result;
  }

  public void lockRequest(UUID requestId) {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", requestId.toString());
  }

  public void insertReservation(Reservation r) {
    jdbc.update(
        "INSERT INTO reward_reservations(id,request_id,member_account_id,product_id,product_name,points_paid,"
            + "pickup_place,last_day,expires_at,status,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?)",
        r.id().toString(), r.requestId().toString(), r.memberAccount().toString(),
        r.productId().toString(), r.productName(), r.pointsPaid(), r.pickupPlace(), java.sql.Date.valueOf(r.lastDay()),
        ts(r.expiresAt()), r.status().name(), ts(r.createdAt()));
  }

  public Optional<Reservation> reservationByRequest(UUID requestId) {
    return first(jdbc.query("SELECT " + RESERVATION_COLUMNS + " FROM reward_reservations r WHERE r.request_id=?",
        this::mapReservation, requestId.toString()));
  }

  public Optional<Reservation> reservation(UUID id) {
    return first(jdbc.query("SELECT " + RESERVATION_COLUMNS + " FROM reward_reservations r WHERE r.id=?",
        this::mapReservation, id.toString()));
  }

  /** Locks the reservation row for a change of its state; reads the row after the lock. */
  public Optional<Reservation> lockReservation(UUID id) {
    var locked = jdbc.queryForList("SELECT id FROM reward_reservations WHERE id=? FOR UPDATE", String.class,
        id.toString());
    return locked.isEmpty() ? Optional.empty() : reservation(id);
  }

  /** The member's READY reservations that can still be collected at {@code now}, soonest deadline first. */
  public List<Reservation> collectable(UUID member, Instant now) {
    return jdbc.query("SELECT " + RESERVATION_COLUMNS + " FROM reward_reservations r WHERE r.member_account_id=?"
            + " AND r.status='READY' AND r.expires_at>? ORDER BY r.expires_at,r.id",
        this::mapReservation, member.toString(), ts(now));
  }

  /** The member's own reservations, newest first; status is an optional filter. */
  public ReservationPage memberPage(UUID member, Status status, int offset, int limit) {
    return page(new ReservationFilter(status, null, Set.of(member), null, null), offset, limit);
  }

  /** Administration's list, newest first. Every filter is optional; an empty members set matches nobody. */
  public ReservationPage adminPage(ReservationFilter filter, int offset, int limit) {
    return page(filter, offset, limit);
  }

  private ReservationPage page(ReservationFilter f, int offset, int limit) {
    var where = new StringBuilder(" WHERE TRUE");
    var args = new ArrayList<Object>();
    if (f.status() != null) {
      where.append(" AND r.status=?");
      args.add(f.status().name());
    }
    if (f.productId() != null) {
      where.append(" AND r.product_id=?");
      args.add(f.productId().toString());
    }
    if (f.members() != null) {
      if (f.members().isEmpty()) return new ReservationPage(List.of(), 0);
      where.append(" AND r.member_account_id IN (").append(String.join(",", Collections.nCopies(f.members().size(), "?")))
          .append(")");
      f.members().forEach(m -> args.add(m.toString()));
    }
    if (f.lastDayFrom() != null) {
      where.append(" AND r.last_day>=?");
      args.add(java.sql.Date.valueOf(f.lastDayFrom()));
    }
    if (f.lastDayTo() != null) {
      where.append(" AND r.last_day<=?");
      args.add(java.sql.Date.valueOf(f.lastDayTo()));
    }
    Integer total = jdbc.queryForObject("SELECT count(*) FROM reward_reservations r" + where, Integer.class,
        args.toArray());
    var pageArgs = new ArrayList<>(args);
    pageArgs.add(limit);
    pageArgs.add(offset);
    var items = jdbc.query("SELECT " + RESERVATION_COLUMNS + " FROM reward_reservations r" + where
        + " ORDER BY r.created_at DESC,r.id LIMIT ? OFFSET ?", this::mapReservation, pageArgs.toArray());
    return new ReservationPage(items, total == null ? 0 : total);
  }

  public void markDelivered(UUID id, Instant now, UUID by, Method method, UUID scan) {
    jdbc.update("UPDATE reward_reservations SET status='DELIVERED',delivered_at=?,delivered_by=?,delivery_method=?,"
            + "delivery_scan_id=? WHERE id=? AND status='READY'",
        ts(now), by.toString(), method.name(), scan.toString(), id.toString());
  }

  public void markExpired(UUID id, Instant now) {
    jdbc.update("UPDATE reward_reservations SET status='EXPIRED',expired_at=? WHERE id=? AND status='READY'", ts(now),
        id.toString());
  }

  /** by is null when the system closes it (the member's account was deleted). */
  public void markCancelled(UUID id, Instant now, UUID by, String reason) {
    jdbc.update("UPDATE reward_reservations SET status='CANCELLED',cancelled_at=?,cancelled_by=?,cancel_reason=?"
            + " WHERE id=? AND status='READY'",
        ts(now), by == null ? null : by.toString(), reason, id.toString());
  }

  /**
   * READY reservations whose deadline has passed, soonest first: the expiry job's work list, read without a lock. It
   * is paged by keyset: pass the last row of the previous page as {@code after} (null for the first page), so rows
   * that keep failing are passed over inside one run instead of being read again.
   */
  public List<Reservation> expired(Instant now, Reservation after, int limit) {
    var sql = new StringBuilder("SELECT " + RESERVATION_COLUMNS
        + " FROM reward_reservations r WHERE r.status='READY' AND r.expires_at<=?");
    var args = new ArrayList<Object>(List.of(ts(now)));
    keyset(sql, args, after);
    sql.append(" ORDER BY r.expires_at,r.id LIMIT ?");
    args.add(limit);
    return jdbc.query(sql.toString(), this::mapReservation, args.toArray());
  }

  /**
   * READY, not yet reminded, not past the deadline, with the last day at most {@code horizon} (a Damascus day) away,
   * soonest first, paged by keyset like {@link #expired}. The bound on {@code expires_at} says the same as the one on
   * {@code last_day} (the deadline is the end of the last day), so the partial index on the deadline limits the scan.
   */
  public List<Reservation> remindable(Instant now, LocalDate horizon, Reservation after, int limit) {
    var sql = new StringBuilder("SELECT " + RESERVATION_COLUMNS + " FROM reward_reservations r WHERE r.status='READY'"
        + " AND r.reminder_sent_at IS NULL AND r.expires_at>? AND r.expires_at<=? AND r.last_day<=?");
    var args = new ArrayList<Object>(List.of(ts(now), ts(RewardRules.expiresAt(horizon)), java.sql.Date.valueOf(horizon)));
    keyset(sql, args, after);
    sql.append(" ORDER BY r.expires_at,r.id LIMIT ?");
    args.add(limit);
    return jdbc.query(sql.toString(), this::mapReservation, args.toArray());
  }

  private static void keyset(StringBuilder sql, List<Object> args, Reservation after) {
    if (after == null) return;
    sql.append(" AND (r.expires_at>? OR (r.expires_at=? AND r.id>?))");
    args.add(ts(after.expiresAt()));
    args.add(ts(after.expiresAt()));
    args.add(after.id().toString());
  }

  /** True when this call set the mark; false when the reservation was reminded (or closed) already. */
  public boolean markReminded(UUID id, Instant now) {
    return jdbc.update("UPDATE reward_reservations SET reminder_sent_at=? WHERE id=? AND status='READY'"
        + " AND reminder_sent_at IS NULL", ts(now), id.toString()) == 1;
  }

  // ---- account deletion ----

  /** Locks every READY reservation of the member in id order, so two erasures cannot interleave. */
  public List<Reservation> lockReady(UUID member) {
    jdbc.queryForList("SELECT id FROM reward_reservations WHERE member_account_id=? AND status='READY'"
        + " ORDER BY id FOR UPDATE", String.class, member.toString());
    return jdbc.query("SELECT " + RESERVATION_COLUMNS + " FROM reward_reservations r WHERE r.member_account_id=?"
        + " AND r.status='READY' ORDER BY r.id", this::mapReservation, member.toString());
  }

  /** Administrators' free-text reasons may name the member: removed with the account. */
  public void clearCancelReasons(UUID member) {
    jdbc.update("UPDATE reward_reservations SET cancel_reason=NULL WHERE member_account_id=? AND cancel_reason IS NOT NULL",
        member.toString());
  }

  /** Scans that no delivery refers to; the ones a delivery refers to stay as part of its history. */
  public void deleteUnusedScans(UUID member) {
    jdbc.update("DELETE FROM reward_pickup_scans s WHERE s.member_account_id=? AND NOT EXISTS"
        + " (SELECT 1 FROM reward_reservations r WHERE r.delivery_scan_id=s.id)", member.toString());
  }

  // ---- hand-over scans ----

  public void insertScan(Scan s) {
    jdbc.update("INSERT INTO reward_pickup_scans(id,member_account_id,card_id,method,scanned_by,created_at,expires_at)"
            + " VALUES (?,?,?,?,?,?,?)",
        s.id().toString(), s.memberAccount().toString(), s.cardId().toString(), s.method().name(),
        s.scannedBy().toString(), ts(s.createdAt()), ts(s.expiresAt()));
  }

  /** A scan is only read: nothing about it changes at delivery, so it is not locked (the reservation is). */
  public Optional<Scan> scan(UUID id) {
    return first(jdbc.query("SELECT id,member_account_id,card_id,method,scanned_by,created_at,expires_at"
        + " FROM reward_pickup_scans WHERE id=?", (r, i) -> new Scan(uuid(r.getString(1)),
        uuid(r.getString(2)), uuid(r.getString(3)), Method.valueOf(r.getString(4)), uuid(r.getString(5)),
        r.getTimestamp(6).toInstant(), r.getTimestamp(7).toInstant()), id.toString()));
  }

  // ---- audit ----

  public void audit(UUID product, UUID reservation, UUID actor, String action, String detail, Instant now) {
    jdbc.update("INSERT INTO reward_admin_events(id,product_id,reservation_id,actor_id,action,detail,created_at)"
            + " VALUES (?,?,?,?,?,?,?)",
        UUID.randomUUID().toString(), str(product), str(reservation), actor.toString(), action, detail, ts(now));
  }

  // ---- mapping ----

  private Product mapProduct(ResultSet r, int row) throws SQLException {
    return new Product(uuid(r.getString(1)), uuid(r.getString(2)), r.getString(3), r.getString(4), r.getString(5),
        r.getLong(6), r.getInt(7), r.getString(8), r.getInt(9), Visibility.valueOf(r.getString(10)),
        uuid(r.getString(11)), r.getTimestamp(12).toInstant(), r.getTimestamp(13).toInstant());
  }

  private Reservation mapReservation(ResultSet r, int row) throws SQLException {
    String method = r.getString(15);
    return new Reservation(uuid(r.getString(1)), uuid(r.getString(2)), uuid(r.getString(3)), uuid(r.getString(4)),
        r.getString(5), r.getLong(6), r.getString(7), r.getDate(8).toLocalDate(), r.getTimestamp(9).toInstant(),
        Status.valueOf(r.getString(10)), r.getTimestamp(11).toInstant(), instant(r.getTimestamp(12)),
        instant(r.getTimestamp(13)), uuid(r.getString(14)), method == null ? null : Method.valueOf(method),
        uuid(r.getString(16)), instant(r.getTimestamp(17)), instant(r.getTimestamp(18)), uuid(r.getString(19)),
        r.getString(20));
  }

  private static Instant instant(Timestamp v) {
    return v == null ? null : v.toInstant();
  }

  private static UUID uuid(String v) {
    return v == null ? null : UUID.fromString(v.strip());
  }

  private static String str(UUID v) {
    return v == null ? null : v.toString();
  }

  private static Timestamp ts(Instant v) {
    return v == null ? null : Timestamp.from(v);
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
