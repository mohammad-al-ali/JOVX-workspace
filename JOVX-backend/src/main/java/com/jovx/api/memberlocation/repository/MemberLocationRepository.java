package com.jovx.api.memberlocation.repository;

import com.jovx.api.memberlocation.model.LocationAggregate.Area;
import com.jovx.api.memberlocation.model.LocationModels.Location;
import com.jovx.api.memberlocation.model.LocationModels.SavedLocation;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowCallbackHandler;
import org.springframework.stereotype.Repository;

/**
 * Module-owned tables: member_locations and member_location_withdrawals, one row per member in each.
 * Coordinates are written here and read only as grid squares. They are bound as parameters, which does not
 * by itself keep them out of logs: TRACE logging of parameters, a database error that quotes a failing row
 * or statement logging on the database server could still include them. The service validates values before
 * they get here.
 */
@Repository
@Profile("local-postgres")
public class MemberLocationRepository {
  private static final String COLUMNS = "member_account_id,latitude,longitude,accuracy_meters,captured_at,saved_at";
  private static final String DELETE_LOCATION = "DELETE FROM member_locations WHERE member_account_id=?";
  private final JdbcTemplate jdbc;

  public MemberLocationRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  public Optional<SavedLocation> find(UUID member) {
    return jdbc.query("SELECT accuracy_meters,captured_at,saved_at FROM member_locations WHERE member_account_id=?",
            (r, i) -> new SavedLocation(r.getInt(1), r.getTimestamp(2).toInstant(), r.getTimestamp(3).toInstant()),
            member.toString())
        .stream().findFirst();
  }

  /** Replaces the member's row, unless the stored position was captured at the same time or later. */
  public void saveIfNewer(Location l) {
    jdbc.update("INSERT INTO member_locations(" + COLUMNS + ") VALUES (?,?,?,?,?,?)"
            + " ON CONFLICT (member_account_id) DO UPDATE SET latitude=EXCLUDED.latitude,longitude=EXCLUDED.longitude,"
            + "accuracy_meters=EXCLUDED.accuracy_meters,captured_at=EXCLUDED.captured_at,saved_at=EXCLUDED.saved_at"
            + " WHERE member_locations.captured_at<EXCLUDED.captured_at",
        l.member().toString(), l.latitude(), l.longitude(), l.accuracyMeters(), ts(l.capturedAt()), ts(l.savedAt()));
  }

  public void delete(UUID member) {
    jdbc.update(DELETE_LOCATION, member.toString());
  }

  public Optional<Instant> withdrawnAt(UUID member) {
    return jdbc.query("SELECT withdrawn_at FROM member_location_withdrawals WHERE member_account_id=?",
            (r, i) -> r.getTimestamp(1).toInstant(), member.toString())
        .stream().findFirst();
  }

  /** Keeps the latest withdrawal time only. */
  public void recordWithdrawal(UUID member, Instant at) {
    jdbc.update("INSERT INTO member_location_withdrawals(member_account_id,withdrawn_at) VALUES (?,?)"
        + " ON CONFLICT (member_account_id) DO UPDATE SET"
        + " withdrawn_at=GREATEST(member_location_withdrawals.withdrawn_at,EXCLUDED.withdrawn_at)",
        member.toString(), ts(at));
  }

  // ---- account deletion ----

  public void erase(UUID member) {
    jdbc.update(DELETE_LOCATION, member.toString());
    jdbc.update("DELETE FROM member_location_withdrawals WHERE member_account_id=?", member.toString());
  }

  /**
   * The grid square (0.1 degree) of every saved position; the positions themselves are not read. The
   * northern and eastern limits of the globe belong to the last square before them.
   */
  public Map<UUID, Area> areas() {
    var areas = new HashMap<UUID, Area>();
    RowCallbackHandler collect =
        r -> areas.put(UUID.fromString(r.getString(1).strip()), new Area(r.getInt(2), r.getInt(3)));
    jdbc.query("SELECT member_account_id,CAST(LEAST(FLOOR(latitude*10),899) AS integer),"
        + "CAST(LEAST(FLOOR(longitude*10),1799) AS integer) FROM member_locations", collect);
    return areas;
  }

  private static Timestamp ts(Instant value) {
    return Timestamp.from(value);
  }
}
