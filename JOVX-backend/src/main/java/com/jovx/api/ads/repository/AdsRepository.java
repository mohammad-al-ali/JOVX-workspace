package com.jovx.api.ads.repository;

import com.jovx.api.ads.model.AdModels.*;
import com.jovx.api.ads.model.PointsBannerModels.Audience;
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

/** Ad tables only (V34). Every time is UTC; days are Damascus calendar days computed by the caller. */
@Repository
@Profile("local-postgres")
public class AdsRepository {
  private static final String COLUMNS =
      "c.id,c.request_id,c.title,c.subtitle,c.image_key,c.destination_type,c.destination_id,c.starts_at,c.ends_at,"
          + "c.priority,c.status,c.created_by,c.created_at,c.updated_at,"
          + "(SELECT string_agg(x.placement,',' ORDER BY x.placement) FROM ad_campaign_placements x"
          + " WHERE x.campaign_id=c.id)";
  private final JdbcTemplate jdbc;

  public AdsRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  // ---- places ----

  /** Every place with the number of its campaigns in force at {@code now} (image set, active, inside the window). */
  public List<PlacementState> placements(Instant now) {
    return jdbc.query(
        "SELECT p.code,p.enabled,p.audience,p.updated_at,(SELECT count(*) FROM ad_campaign_placements x"
            + " JOIN ad_campaigns c ON c.id=x.campaign_id WHERE x.placement=p.code AND c.status='ACTIVE'"
            + " AND c.image_key IS NOT NULL AND c.starts_at<=? AND c.ends_at>?) FROM ad_placements p ORDER BY p.code",
        (r, i) -> new PlacementState(Placement.valueOf(r.getString(1)), r.getBoolean(2),
            Audience.valueOf(r.getString(3)), r.getTimestamp(4).toInstant(), r.getInt(5)),
        ts(now), ts(now));
  }

  /** Locks the place row; empty only if the seed rows are missing. */
  public Optional<Boolean> lockPlacement(Placement placement) {
    return jdbc.query("SELECT enabled FROM ad_placements WHERE code=? FOR UPDATE", (r, i) -> r.getBoolean(1),
        placement.name()).stream().findFirst();
  }

  public void setPlacement(Placement placement, boolean enabled, UUID actor, Instant now) {
    jdbc.update("UPDATE ad_placements SET enabled=?,updated_at=?,updated_by=? WHERE code=?",
        enabled, ts(now), actor.toString(), placement.name());
  }

  /** Who sees the place; empty only if the seed rows are missing. */
  public Optional<Audience> audience(Placement placement) {
    return jdbc.query("SELECT audience FROM ad_placements WHERE code=?",
        (r, i) -> Audience.valueOf(r.getString(1)), placement.name()).stream().findFirst();
  }

  public void setAudience(Placement placement, Audience audience, UUID actor, Instant now) {
    jdbc.update("UPDATE ad_placements SET audience=?,updated_at=?,updated_by=? WHERE code=?",
        audience.name(), ts(now), actor.toString(), placement.name());
  }

  // ---- campaigns ----

  public void insert(Campaign c) {
    jdbc.update(
        "INSERT INTO ad_campaigns(id,request_id,title,subtitle,image_key,destination_type,destination_id,starts_at,"
            + "ends_at,priority,status,created_by,created_at,updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
        c.id().toString(), c.requestId().toString(), c.title(), c.subtitle(), c.imageKey(), c.destinationType().name(),
        str(c.destinationId()), ts(c.startsAt()), ts(c.endsAt()), c.priority(), c.status().name(),
        c.createdBy().toString(), ts(c.createdAt()), ts(c.updatedAt()));
    insertPlacements(c.id(), c.placements());
  }

  public Optional<Campaign> byRequest(UUID requestId) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM ad_campaigns c WHERE c.request_id=?", this::mapCampaign,
        requestId.toString()));
  }

  public Optional<Campaign> campaign(UUID id) {
    return first(jdbc.query("SELECT " + COLUMNS + " FROM ad_campaigns c WHERE c.id=?", this::mapCampaign, id.toString()));
  }

  /** Locks the campaign row for a change. */
  public Optional<Campaign> lock(UUID id) {
    var locked = jdbc.queryForList("SELECT id FROM ad_campaigns WHERE id=? FOR UPDATE", String.class, id.toString());
    return locked.isEmpty() ? Optional.empty() : campaign(id);
  }

  public void update(UUID id, CampaignDraft d, Instant now) {
    jdbc.update(
        "UPDATE ad_campaigns SET title=?,subtitle=?,destination_type=?,destination_id=?,starts_at=?,ends_at=?,"
            + "priority=?,updated_at=? WHERE id=?",
        d.title(), d.subtitle(), d.destinationType().name(), str(d.destinationId()), ts(d.startsAt()),
        ts(d.endsAt()), d.priority(), ts(now), id.toString());
    jdbc.update("DELETE FROM ad_campaign_placements WHERE campaign_id=?", id.toString());
    insertPlacements(id, d.placements());
  }

  public void setStatus(UUID id, CampaignStatus status, Instant now) {
    jdbc.update("UPDATE ad_campaigns SET status=?,updated_at=? WHERE id=?", status.name(), ts(now), id.toString());
  }

  public void setImage(UUID id, String key, Instant now) {
    jdbc.update("UPDATE ad_campaigns SET image_key=?,updated_at=? WHERE id=?", key, ts(now), id.toString());
  }

  /** Newest first; status and placement are optional filters. */
  public CampaignPage page(CampaignStatus status, Placement placement, int offset, int limit) {
    var where = new StringBuilder(" WHERE TRUE");
    var args = new ArrayList<Object>();
    if (status != null) {
      where.append(" AND c.status=?");
      args.add(status.name());
    }
    if (placement != null) {
      where.append(" AND EXISTS (SELECT 1 FROM ad_campaign_placements f WHERE f.campaign_id=c.id AND f.placement=?)");
      args.add(placement.name());
    }
    Integer total = jdbc.queryForObject("SELECT count(*) FROM ad_campaigns c" + where, Integer.class, args.toArray());
    var pageArgs = new ArrayList<>(args);
    pageArgs.add(limit);
    pageArgs.add(offset);
    var items = jdbc.query("SELECT " + COLUMNS + " FROM ad_campaigns c" + where
        + " ORDER BY c.created_at DESC,c.id LIMIT ? OFFSET ?", this::mapCampaign, pageArgs.toArray());
    return new CampaignPage(items, total == null ? 0 : total);
  }

  /**
   * Campaigns in force in an enabled place at {@code now}: active, image set, inside the window. Empty when the
   * place is switched off.
   */
  public List<Campaign> inForce(Placement placement, Instant now) {
    return jdbc.query(
        "SELECT " + COLUMNS + " FROM ad_campaigns c JOIN ad_campaign_placements x ON x.campaign_id=c.id"
            + " JOIN ad_placements p ON p.code=x.placement"
            + " WHERE x.placement=? AND p.enabled AND c.status='ACTIVE' AND c.image_key IS NOT NULL"
            + " AND c.starts_at<=? AND c.ends_at>?",
        this::mapCampaign, placement.name(), ts(now), ts(now));
  }

  // ---- counts ----

  /** True when this event id was not seen before (and is now recorded); false for a repeat. */
  public boolean recordReceipt(UUID eventId, Instant now) {
    return jdbc.update("INSERT INTO ad_event_receipts(event_id,received_at) VALUES (?,?) ON CONFLICT DO NOTHING",
        eventId.toString(), ts(now)) == 1;
  }

  public void count(UUID campaign, Placement placement, LocalDate day, EventType type) {
    String column = type == EventType.VIEW ? "views" : "clicks";
    jdbc.update("INSERT INTO ad_daily_counts(campaign_id,placement,day," + column + ") VALUES (?,?,?,1)"
            + " ON CONFLICT (campaign_id,placement,day) DO UPDATE SET " + column + "=ad_daily_counts." + column + "+1",
        campaign.toString(), placement.name(), java.sql.Date.valueOf(day));
  }

  /** Rows of one campaign between two days inclusive, by day then place. */
  public List<DailyCount> counts(UUID campaign, LocalDate from, LocalDate to) {
    return jdbc.query(
        "SELECT day,placement,views,clicks FROM ad_daily_counts WHERE campaign_id=? AND day BETWEEN ? AND ?"
            + " ORDER BY day,placement",
        (r, i) -> new DailyCount(r.getDate(1).toLocalDate(), Placement.valueOf(r.getString(2)), r.getLong(3),
            r.getLong(4)),
        campaign.toString(), java.sql.Date.valueOf(from), java.sql.Date.valueOf(to));
  }

  public int deleteReceiptsBefore(Instant cutoff) {
    return jdbc.update("DELETE FROM ad_event_receipts WHERE received_at<?", ts(cutoff));
  }

  // ---- audit ----

  public void audit(UUID campaign, Placement placement, UUID actor, String action, Instant now) {
    jdbc.update("INSERT INTO ad_admin_events(id,campaign_id,placement,actor_id,action,created_at) VALUES (?,?,?,?,?,?)",
        UUID.randomUUID().toString(), str(campaign), placement == null ? null : placement.name(), actor.toString(),
        action, ts(now));
  }

  private void insertPlacements(UUID campaign, Set<Placement> placements) {
    for (var p : placements)
      jdbc.update("INSERT INTO ad_campaign_placements(campaign_id,placement) VALUES (?,?)", campaign.toString(),
          p.name());
  }

  private Campaign mapCampaign(ResultSet r, int row) throws SQLException {
    var placements = EnumSet.noneOf(Placement.class);
    String joined = r.getString(15);
    if (joined != null) for (var p : joined.split(",")) placements.add(Placement.valueOf(p.strip()));
    return new Campaign(uuid(r.getString(1)), uuid(r.getString(2)), r.getString(3), r.getString(4), r.getString(5),
        DestinationType.valueOf(r.getString(6)), uuid(r.getString(7)), r.getTimestamp(8).toInstant(),
        r.getTimestamp(9).toInstant(), r.getInt(10), CampaignStatus.valueOf(r.getString(11)), placements,
        uuid(r.getString(12)), r.getTimestamp(13).toInstant(), r.getTimestamp(14).toInstant());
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
