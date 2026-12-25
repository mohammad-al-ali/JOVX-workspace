package com.jovx.api.ads.repository;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import com.jovx.api.ads.model.PointsBannerModels.PointsBanner;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** The points banner tables only (V45, V47). The banner is the single row with id 1. Every time is UTC. */
@Repository
@Profile("local-postgres")
public class PointsBannerRepository {
  private static final String COLUMNS = "title,body,image_key,enabled,audience,updated_at,updated_by";
  private final JdbcTemplate jdbc;

  public PointsBannerRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  public PointsBanner find() {
    return jdbc.queryForObject("SELECT " + COLUMNS + " FROM points_banner WHERE id=1", this::map);
  }

  /** Locks the row for the rest of the transaction. */
  public PointsBanner lock() {
    return jdbc.queryForObject("SELECT " + COLUMNS + " FROM points_banner WHERE id=1 FOR UPDATE", this::map);
  }

  public void save(String title, String text, boolean enabled, Audience audience, UUID actor, Instant now) {
    jdbc.update("UPDATE points_banner SET title=?,body=?,enabled=?,audience=?,updated_at=?,updated_by=? WHERE id=1",
        title, text, enabled, audience.name(), Timestamp.from(now), actor.toString());
  }

  public void setImage(String key, UUID actor, Instant now) {
    jdbc.update("UPDATE points_banner SET image_key=?,updated_at=?,updated_by=? WHERE id=1", key, Timestamp.from(now),
        actor.toString());
  }

  public void audit(UUID actor, String action, Instant now) {
    jdbc.update("INSERT INTO points_banner_events(id,actor_id,action,created_at) VALUES (?,?,?,?)",
        UUID.randomUUID().toString(), actor.toString(), action, Timestamp.from(now));
  }

  private PointsBanner map(ResultSet r, int row) throws SQLException {
    String by = r.getString(7);
    return new PointsBanner(r.getString(1), r.getString(2), r.getString(3), r.getBoolean(4),
        Audience.valueOf(r.getString(5)), r.getTimestamp(6).toInstant(), by == null ? null : UUID.fromString(by.strip()));
  }
}
