package com.jovx.api.memberlocation.repository;

import com.jovx.api.memberlocation.model.LocationAggregate;
import com.jovx.api.memberlocation.model.LocationAggregate.Area;
import com.jovx.api.memberlocation.model.LocationAggregate.AreaCount;
import com.jovx.api.memberlocation.model.ReportSnapshot;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.util.*;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** Module-owned tables: member_location_reports and its cells. They hold published aggregates only. */
@Repository
@Profile("local-postgres")
public class LocationReportRepository {
  private final JdbcTemplate jdbc;

  public LocationReportRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /** Serializes taking the report; held until the transaction ends. */
  public void lock() {
    jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", "member-location-report");
  }

  public Optional<ReportSnapshot> latest() {
    return jdbc.query("SELECT report_date,generated_at,suppressed_member_count FROM member_location_reports"
            + " ORDER BY report_date DESC LIMIT 1",
            (r, i) -> {
              var day = r.getObject(1, LocalDate.class);
              return new ReportSnapshot(day, r.getTimestamp(2).toInstant(),
                  new LocationAggregate(cells(day), r.getInt(3)));
            })
        .stream().findFirst();
  }

  /** Keeps this report only; the cells of earlier ones go with them. */
  public void replace(ReportSnapshot snapshot) {
    jdbc.update("DELETE FROM member_location_reports");
    jdbc.update("INSERT INTO member_location_reports(report_date,generated_at,suppressed_member_count) VALUES (?,?,?)",
        snapshot.day(), Timestamp.from(snapshot.generatedAt()), snapshot.aggregate().suppressedMembers());
    jdbc.batchUpdate("INSERT INTO member_location_report_cells(report_date,latitude_index,longitude_index,member_count)"
            + " VALUES (?,?,?,?)",
        snapshot.aggregate().areas().stream()
            .map(c -> new Object[] {snapshot.day(), c.area().latitudeIndex(), c.area().longitudeIndex(), c.members()})
            .toList());
  }

  private List<AreaCount> cells(LocalDate day) {
    return jdbc.query("SELECT latitude_index,longitude_index,member_count FROM member_location_report_cells"
            + " WHERE report_date=? ORDER BY latitude_index,longitude_index",
        (r, i) -> new AreaCount(new Area(r.getInt(1), r.getInt(2)), r.getInt(3)), day);
  }
}
