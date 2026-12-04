package com.jovx.api.ratings.repository;

import static com.jovx.api.ratings.model.RatingModels.MAX_SORT_ORDER;

import com.jovx.api.ratings.model.RatingModels.*;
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

/**
 * Module-owned tables: partner_ratings, partner_rating_reasons, partner_rating_moderations. Everything the public,
 * the partner and the summaries see is filtered on {@code status='VISIBLE'}: a hidden rating counts nowhere but in
 * administration's list.
 */
@Repository
@Profile("local-postgres")
public class RatingRepository {
  private static final String COLUMNS = "r.id,r.partner_id,r.account_id,r.stars,r.reason_id,r.status,r.hidden_reason,"
      + "r.hidden_by,r.hidden_at,r.created_at,r.updated_at";
  private static final String LISTED_FROM = "SELECT " + COLUMNS + ",x.label FROM partner_ratings r"
      + " LEFT JOIN partner_rating_reasons x ON x.id=r.reason_id";
  private static final String REASON_COLUMNS = "id,label,active,sort_order,created_at,updated_at";
  private static final String NEWEST_FIRST = " ORDER BY r.updated_at DESC,r.id DESC LIMIT ? OFFSET ?";
  private static final String VISIBLE = "r.status='VISIBLE'";
  private final JdbcTemplate jdbc;

  public RatingRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- ratings ----

  public Optional<Rating> rating(UUID id) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM partner_ratings r WHERE r.id=?", RATING, id.toString()));
  }

  public Optional<Rating> lock(UUID id) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM partner_ratings r WHERE r.id=? FOR UPDATE", RATING,
        id.toString()));
  }

  /** The account's rating of the partner, locked until the transaction ends. */
  public Optional<Rating> lockOwn(UUID partner, UUID account) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM partner_ratings r WHERE r.partner_id=? AND r.account_id=?"
        + " FOR UPDATE", RATING, partner.toString(), account.toString()));
  }

  public Optional<Listed> own(UUID partner, UUID account) {
    return first(jdbc.query(LISTED_FROM + " WHERE r.partner_id=? AND r.account_id=?", LISTED, partner.toString(),
        account.toString()));
  }

  /**
   * Stores a first rating unless the account already rated the partner meanwhile (then it waits for that
   * transaction and returns false, and the caller reads the stored one).
   */
  public boolean insert(Rating r) {
    return jdbc.update("INSERT INTO partner_ratings(id,partner_id,account_id,stars,reason_id,status,hidden_reason,"
            + "hidden_by,hidden_at,created_at,updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?)"
            + " ON CONFLICT (\"partner_id\",\"account_id\") DO NOTHING",
        r.id().toString(), r.partnerId().toString(), r.account().toString(), r.stars(), str(r.reasonId()),
        r.status().name(), r.hiddenReason(), str(r.hiddenBy()), ts(r.hiddenAt()), ts(r.createdAt()),
        ts(r.updatedAt())) == 1;
  }

  /** Stores a new state; the caller holds the row lock. */
  public void update(Rating r) {
    if (jdbc.update("UPDATE partner_ratings SET stars=?,reason_id=?,status=?,hidden_reason=?,hidden_by=?,hidden_at=?,"
            + "updated_at=? WHERE id=?",
        r.stars(), str(r.reasonId()), r.status().name(), r.hiddenReason(), str(r.hiddenBy()), ts(r.hiddenAt()),
        ts(r.updatedAt()), r.id().toString()) != 1)
      throw new IllegalStateException("Rating was not updated");
  }

  /** Visible ratings of the partner per number of stars. */
  public Summary summary(UUID partner) {
    var perStar = new HashMap<Integer, Integer>();
    jdbc.query("SELECT r.stars,COUNT(*) FROM partner_ratings r WHERE r.partner_id=? AND " + VISIBLE
        + " GROUP BY r.stars", (RowMapper<Void>) (row, i) -> {
          perStar.put(row.getInt(1), row.getInt(2));
          return null;
        }, partner.toString());
    return new Summary(perStar);
  }

  /** Count and sum of visible stars for each partner that has any; one query for the whole page. */
  public Map<UUID, Totals> totals(Collection<UUID> partners) {
    if (partners.isEmpty()) return Map.of();
    var keys = partners.stream().map(UUID::toString).toList();
    String marks = String.join(",", Collections.nCopies(keys.size(), "?"));
    var result = new HashMap<UUID, Totals>();
    jdbc.query("SELECT r.partner_id,COUNT(*),SUM(r.stars) FROM partner_ratings r WHERE r.partner_id IN (" + marks
        + ") AND " + VISIBLE + " GROUP BY r.partner_id", (RowMapper<Void>) (row, i) -> {
          result.put(uuid(row, 1), new Totals(row.getInt(2), row.getLong(3)));
          return null;
        }, keys.toArray());
    return result;
  }

  /** The partner's visible ratings, newest change first. */
  public List<Listed> visible(UUID partner, int limit, int offset) {
    return jdbc.query(LISTED_FROM + " WHERE r.partner_id=? AND " + VISIBLE + NEWEST_FIRST, LISTED,
        partner.toString(), limit, offset);
  }

  /** Administration: every rating, optionally of one partner and/or in one status, newest change first. */
  public List<Listed> all(UUID partner, Status status, int limit, int offset) {
    var filter = adminFilter(partner, status);
    var args = new ArrayList<>(filter.args());
    args.add(limit);
    args.add(offset);
    return jdbc.query(LISTED_FROM + filter.where() + NEWEST_FIRST, LISTED, args.toArray());
  }

  public long countAll(UUID partner, Status status) {
    var filter = adminFilter(partner, status);
    return jdbc.queryForObject("SELECT COUNT(*) FROM partner_ratings r" + filter.where(), Long.class,
        filter.args().toArray());
  }

  private record Filter(String where, List<Object> args) {}

  private static Filter adminFilter(UUID partner, Status status) {
    var clauses = new ArrayList<String>();
    var args = new ArrayList<Object>();
    if (partner != null) {
      clauses.add("r.partner_id=?");
      args.add(partner.toString());
    }
    if (status != null) {
      clauses.add("r.status=?");
      args.add(status.name());
    }
    return new Filter(clauses.isEmpty() ? "" : " WHERE " + String.join(" AND ", clauses), args);
  }

  /** Audit of a hide (with its reason) or a restore (without). */
  public void moderation(UUID rating, String action, String reason, UUID actor, Instant at) {
    jdbc.update("INSERT INTO partner_rating_moderations(id,rating_id,action,reason,actor_id,created_at)"
        + " VALUES (?,?,?,?,?,?)", UUID.randomUUID().toString(), rating.toString(), action, reason, actor.toString(),
        ts(at));
  }

  // ---- account deletion ----

  /** The moderation history goes with each rating (ON DELETE CASCADE). */
  public void eraseAccount(UUID account) {
    jdbc.update("DELETE FROM partner_ratings WHERE account_id=?", account.toString());
  }

  // ---- reasons ----

  /** Serializes the commands that create or rename reasons, so two labels cannot cross. */
  public void lockReasons() {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", "partner-rating-reasons");
  }

  /** In display order; only those members may choose when {@code activeOnly}. */
  public List<Reason> reasons(boolean activeOnly) {
    return jdbc.query("SELECT " + REASON_COLUMNS + " FROM partner_rating_reasons"
        + (activeOnly ? " WHERE active" : "") + " ORDER BY sort_order,id", REASON);
  }

  /** Shared lock: a reason cannot be switched off while a rating that chose it is being saved. */
  public Optional<Reason> reasonForShare(UUID id) {
    return first(jdbc.query("SELECT " + REASON_COLUMNS + " FROM partner_rating_reasons WHERE id=? FOR SHARE", REASON,
        id.toString()));
  }

  public Optional<Reason> lockReason(UUID id) {
    return first(jdbc.query("SELECT " + REASON_COLUMNS + " FROM partner_rating_reasons WHERE id=? FOR UPDATE", REASON,
        id.toString()));
  }

  public Optional<String> reasonLabel(UUID id) {
    return first(jdbc.queryForList("SELECT label FROM partner_rating_reasons WHERE id=?", String.class, id.toString()));
  }

  public Optional<Reason> reasonByLabel(String label) {
    return first(jdbc.query("SELECT " + REASON_COLUMNS + " FROM partner_rating_reasons WHERE label=?", REASON, label));
  }

  /** After the last reason, in steps of 10; 10 for the first. */
  public int nextSortOrder() {
    Integer last = jdbc.queryForObject("SELECT MAX(sort_order) FROM partner_rating_reasons", Integer.class);
    return last == null ? 10 : Math.min(last + 10, MAX_SORT_ORDER);
  }

  public Reason insertReason(String label, int sortOrder, Instant now) {
    UUID id = UUID.randomUUID();
    jdbc.update("INSERT INTO partner_rating_reasons(id,label,active,sort_order,created_at,updated_at)"
        + " VALUES (?,?,TRUE,?,?,?)", id.toString(), label, sortOrder, ts(now), ts(now));
    return new Reason(id, label, true, sortOrder, now, now);
  }

  public void updateReason(Reason r) {
    if (jdbc.update("UPDATE partner_rating_reasons SET label=?,active=?,sort_order=?,updated_at=? WHERE id=?",
        r.label(), r.active(), r.sortOrder(), ts(r.updatedAt()), r.id().toString()) != 1)
      throw new IllegalStateException("Reason was not updated");
  }

  // ---- mapping ----

  private static final RowMapper<Rating> RATING = (r, i) -> new Rating(uuid(r, 1), uuid(r, 2), uuid(r, 3),
      r.getInt(4), nullableUuid(r, 5), Status.valueOf(r.getString(6)), r.getString(7),
      nullableUuid(r, 8), instant(r, 9), instant(r, 10), instant(r, 11));
  private static final RowMapper<Listed> LISTED = (r, i) -> new Listed(RATING.mapRow(r, i), r.getString(12));
  private static final RowMapper<Reason> REASON = (r, i) -> new Reason(uuid(r, 1), r.getString(2), r.getBoolean(3),
      r.getInt(4), instant(r, 5), instant(r, 6));

  private static UUID uuid(ResultSet r, int column) throws SQLException {
    return UUID.fromString(r.getString(column).strip());
  }

  private static UUID nullableUuid(ResultSet r, int column) throws SQLException {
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

  private static String str(UUID v) {
    return v == null ? null : v.toString();
  }

  private static <T> Optional<T> first(List<T> rows) {
    return rows.isEmpty() ? Optional.empty() : Optional.of(rows.getFirst());
  }
}
