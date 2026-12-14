package com.jovx.api.security.internal.sessions;

import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import javax.sql.DataSource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

public final class AttemptLimiter implements com.jovx.api.security.api.ActionLimits {
    /** The public credential buckets that share the login limits (the others use the token limits). */
    private static final java.util.Set<String> LOGIN_LIMIT_BUCKETS =
        java.util.Set.of("login", "claim", "recovery", "card-state", "card-login");
    private final JdbcTemplate jdbc;
    private final TransactionTemplate tx;
    private final Clock clock;
    private final AuthSettings settings;
    public AttemptLimiter(DataSource source, Clock clock, AuthSettings settings) {
        jdbc = new JdbcTemplate(source); tx = new TransactionTemplate(new JdbcTransactionManager(source));
        this.clock = clock; this.settings = settings;
    }
    public void consume(String operation, String address) {
        // The public credential routes share the login limits, each in its own bucket.
        boolean login = LOGIN_LIMIT_BUCKETS.contains(operation);
        int limit = login ? settings.loginIpLimit() : settings.tokenIpLimit();
        Duration window = login ? settings.loginIpWindow() : settings.tokenIpWindow();
        // Bounded cleanup is separate from the locked bucket transaction.
        jdbc.update("DELETE FROM identity_auth_rate_limits WHERE bucket_key IN (SELECT bucket_key FROM identity_auth_rate_limits WHERE expires_at < ? ORDER BY expires_at LIMIT 100)",
            Timestamp.from(clock.instant().minus(Duration.ofDays(1))));
        long retry = reserve(operation + ":" + address, limit, window);
        if (retry > 0) throw new AuthFailure(429, "RATE_LIMITED", retry);
    }
    /**
     * Takes one of {@code limit} places in the key's fixed window, committed before the caller does the work
     * being limited, so parallel callers cannot exceed it. Returns 0 when taken, otherwise the seconds until
     * the window ends. A refused call changes nothing. Only the digest of the key is stored.
     */
    @Override public long reserve(String key, int limit, Duration window) {
        String bucket = TokenSupport.digest(key);
        return tx.execute(status -> {
            var now = clock.instant();
            jdbc.update("INSERT INTO identity_auth_rate_limits (bucket_key,expires_at,attempts) VALUES (?,?,0) ON CONFLICT (bucket_key) DO NOTHING",
                bucket, Timestamp.from(now.plus(window)));
            var state = jdbc.queryForObject("SELECT expires_at,attempts FROM identity_auth_rate_limits WHERE bucket_key=? FOR UPDATE",
                (row,index) -> new Bucket(row.getTimestamp(1).toInstant(),row.getInt(2)), bucket);
            var expires = state.expires();
            int count = state.attempts();
            if (!expires.isAfter(now)) {
                jdbc.update("UPDATE identity_auth_rate_limits SET expires_at=?,attempts=1 WHERE bucket_key=?", Timestamp.from(now.plus(window)), bucket);
                return 0L;
            }
            if (count >= limit) return Math.max(1L, Duration.between(now, expires).toSeconds() + 1);
            jdbc.update("UPDATE identity_auth_rate_limits SET attempts=attempts+1 WHERE bucket_key=?", bucket);
            return 0L;
        });
    }
    /** Forgets the key's window, for a caller that proved itself. Joins the caller's transaction. */
    public void release(String key) {
        jdbc.update("DELETE FROM identity_auth_rate_limits WHERE bucket_key=?", TokenSupport.digest(key));
    }
    private record Bucket(java.time.Instant expires,int attempts) {}
}
