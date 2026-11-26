package com.jovx.api.mediacleanup.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import javax.sql.DataSource;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** Module-owned table: pending_object_deletions. */
@Repository
@Profile("local-postgres")
public class PendingDeletionRepository {
  private final JdbcTemplate jdbc;

  public PendingDeletionRepository(DataSource source) {
    jdbc = new JdbcTemplate(source);
  }

  /** Due at once; a key already recorded keeps its state. */
  public void add(String key, Instant now) {
    jdbc.update("INSERT INTO pending_object_deletions(object_key,created_at,attempts,next_attempt_at) VALUES (?,?,0,?)"
        + " ON CONFLICT (object_key) DO NOTHING", key, ts(now), ts(now));
  }

  /**
   * Takes due rows for this run by moving their next attempt to {@code leasedUntil}, in one statement:
   * other instances skip them, and a run that dies leaves them to be taken again.
   */
  public List<Claimed> claimDue(Instant now, Instant leasedUntil, int limit) {
    return jdbc.query("UPDATE pending_object_deletions SET next_attempt_at=? WHERE object_key IN"
            + " (SELECT object_key FROM pending_object_deletions WHERE next_attempt_at<=?"
            + " ORDER BY next_attempt_at LIMIT ? FOR UPDATE SKIP LOCKED) RETURNING object_key,attempts",
        (r, i) -> new Claimed(r.getString(1), r.getInt(2)), ts(leasedUntil), ts(now), limit);
  }

  /** Records a failed try, creating the row when the key was not recorded yet. */
  public void failed(String key, int attempts, Instant next, Instant now) {
    jdbc.update("INSERT INTO pending_object_deletions(object_key,created_at,attempts,next_attempt_at) VALUES (?,?,?,?)"
            + " ON CONFLICT (object_key) DO UPDATE SET attempts=EXCLUDED.attempts,next_attempt_at=EXCLUDED.next_attempt_at",
        key, ts(now), attempts, ts(next));
  }

  public void remove(String key) {
    jdbc.update("DELETE FROM pending_object_deletions WHERE object_key=?", key);
  }

  public record Claimed(String key, int attempts) {}

  private static Timestamp ts(Instant v) {
    return Timestamp.from(v);
  }
}
