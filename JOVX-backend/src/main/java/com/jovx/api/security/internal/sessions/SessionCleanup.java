package com.jovx.api.security.internal.sessions;

import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import javax.sql.DataSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Deletes sign-ins that ended (reached their end, or were withdrawn) more than the retention ago, with their refresh
 * tokens. Nothing else ever deletes from {@code identity_sessions} or {@code identity_refresh_tokens}, and every login
 * and refresh adds rows. The audit trail ({@code identity_auth_events}) keeps its {@code session_id} and is not touched.
 *
 * <p>Safe for what still reads ended sessions: a refresh token never outlives its session (same expiry), a withdrawn
 * session takes no new token, and a card code made offline stops at most 7 days after its session's end
 * ({@code member_offline_devices}, V30) plus the offline code validity. The retention must therefore exceed that
 * validity (checked at start); a missing session counts as ended for {@link com.jovx.api.security.api.SessionStanding},
 * so deleting can only end things, never revive them. One instance is assumed: with several, add an advisory lock.
 */
public final class SessionCleanup {
    static final int BATCH = 1000;
    static final int MAX_BATCHES = 50;
    /** Margin kept beyond the offline code validity, for clocks and the daily schedule. */
    static final Duration MARGIN = Duration.ofDays(1);
    private static final Logger log = LoggerFactory.getLogger(SessionCleanup.class);

    private final JdbcTemplate jdbc;
    private final TransactionTemplate tx;
    private final Clock clock;
    private final Duration retention;
    private final boolean enabled;

    /**
     * @param offlineValidity how long a phone's offline codes keep working after its last contact
     *     ({@code jovx.membership.offline-code.validity}); the retention must exceed it by at least {@link #MARGIN},
     *     otherwise deleting a session would stop codes that should still work.
     */
    public SessionCleanup(DataSource source, Clock clock, Duration retention, Duration offlineValidity, boolean enabled) {
        if (retention == null || offlineValidity == null || retention.compareTo(offlineValidity.plus(MARGIN)) < 0) {
            throw new IllegalArgumentException("Session retention (" + retention + ") must be at least the offline card code validity ("
                + offlineValidity + ") plus one day: those codes outlive their session by up to that validity");
        }
        jdbc = new JdbcTemplate(source);
        tx = new TransactionTemplate(new JdbcTransactionManager(source));
        this.clock = clock;
        this.retention = retention;
        this.enabled = enabled;
        log.info("Session cleanup {}: sessions are removed {} after their end", enabled ? "on" : "off", retention);
    }

    @Scheduled(cron = "${jovx.security.sessions.cleanup.cron:0 0 4 * * *}", zone = "Asia/Damascus")
    void scheduled() {
        if (!enabled) return;
        int removed = run();
        if (removed > 0) log.info("Removed {} sessions that ended more than {} ago", removed, retention);
    }

    /** Up to {@value #MAX_BATCHES} batches of {@value #BATCH}, each in its own transaction; returns the sessions removed. */
    public int run() {
        Timestamp cutoff = Timestamp.from(clock.instant().minus(retention));
        int total = 0;
        for (int i = 0; i < MAX_BATCHES; i++) {
            Integer removed = tx.execute(status -> batch(cutoff));
            total += removed == null ? 0 : removed;
            if (removed == null || removed < BATCH) break;
        }
        return total;
    }

    private int batch(Timestamp cutoff) {
        // One OR lets PostgreSQL combine the two V32 indexes (BitmapOr) and stop at the limit.
        List<String> ids = jdbc.queryForList(
            "SELECT id FROM identity_sessions WHERE expires_at < ? OR revoked_at < ? LIMIT ?", String.class, cutoff, cutoff, BATCH);
        if (ids.isEmpty()) return 0;
        String in = String.join(",", Collections.nCopies(ids.size(), "?"));
        // Tokens before sessions: refresh and logout lock the token row first, then the session, so this order
        // cannot deadlock with them. No new token can appear in between: these sessions are not usable any more.
        jdbc.update("DELETE FROM identity_refresh_tokens WHERE session_id IN (" + in + ")", ids.toArray());
        var arguments = new ArrayList<Object>(ids);
        arguments.add(cutoff);
        arguments.add(cutoff);
        return jdbc.update("DELETE FROM identity_sessions WHERE id IN (" + in + ") AND (expires_at < ? OR revoked_at < ?)",
            arguments.toArray());
    }
}
