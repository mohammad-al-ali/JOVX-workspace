package com.jovx.api.security.internal.sessions;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.security.internal.accounts.AccountRole;
import com.jovx.api.security.internal.accounts.JdbcAccountStore;
import com.jovx.api.security.internal.accounts.SixDigitPinEncoder;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.UUID;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** Removal of ended sign-ins against the isolated PostgreSQL, with every migration applied (V32 included). */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class SessionCleanupPostgresTest {
    private static final String DATABASE = "jovx_sessions_test_" + UUID.randomUUID().toString().replace("-", "");
    private static final String URL = "jdbc:postgresql://127.0.0.1:15432/";
    private static final String OPTIONS = "?connectTimeout=5&socketTimeout=30&options=-c%20TimeZone=UTC";
    private static final Instant NOW = Instant.parse("2026-12-03T01:00:00Z");
    private static final java.util.concurrent.atomic.AtomicInteger PHONES = new java.util.concurrent.atomic.AtomicInteger(1000);
    private static DriverManagerDataSource source;
    private static JdbcTemplate admin;
    private static JdbcTemplate jdbc;
    private static boolean created;
    private SessionCleanup cleanup;

    @BeforeAll static void initialize() throws Exception {
        String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).trim();
        admin = new JdbcTemplate(new DriverManagerDataSource(URL + "postgres" + OPTIONS, "postgres", password));
        String directory = admin.queryForObject("SHOW data_directory", String.class).replace('\\', '/').toLowerCase();
        assertTrue(directory.endsWith("/outputs/jovx/.local/postgres-native/data"), "Tests require the isolated native instance");
        assertTrue(DATABASE.matches("jovx_sessions_test_[a-f0-9]{32}"));
        admin.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
        created = true;
        source = new DriverManagerDataSource(URL + DATABASE + OPTIONS, "postgres", password);
        jdbc = new JdbcTemplate(source);
        Flyway.configure().dataSource(source).locations("classpath:db/postgresql")
            .cleanDisabled(true).validateMigrationNaming(true).load().migrate();
    }

    @AfterAll static void drop() {
        if (created && DATABASE.matches("jovx_sessions_test_[a-f0-9]{32}")) admin.execute("DROP DATABASE " + DATABASE);
    }

    @BeforeEach void fresh() {
        jdbc.update("DELETE FROM identity_refresh_tokens");
        jdbc.update("DELETE FROM identity_sessions");
        cleanup = new SessionCleanup(source, Clock.fixed(NOW, ZoneOffset.UTC), Duration.ofDays(30), Duration.ofDays(7), true);
    }

    @Test void migrationV32AddsTheTwoSessionIndexes() {
        assertEquals(1, jdbc.queryForObject("SELECT COUNT(*) FROM pg_indexes WHERE indexname='identity_sessions_ix_expires'", Integer.class));
        assertEquals(1, jdbc.queryForObject(
            "SELECT COUNT(*) FROM pg_indexes WHERE indexname='identity_sessions_ix_revoked' AND indexdef LIKE '%WHERE (revoked_at IS NOT NULL)%'", Integer.class));
    }

    @Test void onlySessionsThatEndedMoreThanTheRetentionAgoGoWithTheirTokensAndTheAuditStays() {
        String expiredLong = session(account(), days(-31), null);
        String expiredRecently = session(account(), days(-29), null);
        String active = session(account(), days(5), null);
        String revokedLong = session(account(), days(10), days(-31));
        String revokedRecently = session(account(), days(10), days(-29));
        String expiredAtTheCutoff = session(account(), days(-30), null);
        for (String id : new String[]{expiredLong, expiredRecently, active, revokedLong, revokedRecently, expiredAtTheCutoff}) {
            token(id, false);
            token(id, true);
        }
        String audited = account();
        jdbc.update("INSERT INTO identity_auth_events(id,account_id,action,session_id,created_at) VALUES (?,?,?,?,?)",
            UUID.randomUUID().toString(), audited, "LOGIN", expiredLong, ts(days(-40)));

        assertEquals(2, cleanup.run());

        assertEquals(0, count("identity_sessions WHERE id IN (?,?)", expiredLong, revokedLong));
        assertEquals(0, count("identity_refresh_tokens WHERE session_id IN (?,?)", expiredLong, revokedLong));
        assertEquals(4, count("identity_sessions WHERE id IN (?,?,?,?)", expiredRecently, active, revokedRecently, expiredAtTheCutoff),
            "younger than 30 days after the end, still active, or exactly at the cutoff: kept");
        assertEquals(8, count("identity_refresh_tokens"));
        assertEquals(1, count("identity_auth_events WHERE session_id=?", expiredLong), "the audit trail keeps the session id");
        assertEquals(0, cleanup.run(), "a second run finds nothing");
    }

    @Test void largeBacklogsAreRemovedInBatchesInOneRun() {
        String owner = account();
        jdbc.update("INSERT INTO identity_sessions(id,account_id,credential_tag,created_at,expires_at,revoked_at) "
            + "SELECT gen_random_uuid()::text, ?, repeat('a',64), ?, ?, ? FROM generate_series(1, ?)",
            owner, ts(days(-60)), ts(days(-50)), ts(days(-55)), SessionCleanup.BATCH * 2 + 5);
        jdbc.update("INSERT INTO identity_refresh_tokens(token_digest,session_id,created_at,expires_at) "
            + "SELECT md5(id) || md5(id || 'x'), id, created_at, expires_at FROM identity_sessions");

        assertEquals(SessionCleanup.BATCH * 2 + 5, cleanup.run());
        assertEquals(0, count("identity_sessions"));
        assertEquals(0, count("identity_refresh_tokens"));
    }

    @Test void oneRunStopsAtItsBatchCapAndTheNextRunTakesTheRest() {
        String owner = account();
        int cap = SessionCleanup.BATCH * SessionCleanup.MAX_BATCHES;
        jdbc.update("INSERT INTO identity_sessions(id,account_id,credential_tag,created_at,expires_at,revoked_at) "
            + "SELECT gen_random_uuid()::text, ?, repeat('a',64), ?, ?, ? FROM generate_series(1, ?)",
            owner, ts(days(-60)), ts(days(-50)), ts(days(-55)), cap + 3);

        assertEquals(cap, cleanup.run());
        assertEquals(3, count("identity_sessions"));
        assertEquals(3, cleanup.run());
    }

    @Test void aDisabledCleanupDoesNothingOnItsSchedule() {
        String id = session(account(), days(-40), null);
        new SessionCleanup(source, Clock.fixed(NOW, ZoneOffset.UTC), Duration.ofDays(30), Duration.ofDays(7), false).scheduled();
        assertEquals(1, count("identity_sessions WHERE id=?", id));
    }

    private static Instant days(int offset) { return NOW.plus(Duration.ofDays(offset)); }
    private static Timestamp ts(Instant value) { return value == null ? null : Timestamp.from(value); }

    private String account() {
        UUID id = UUID.randomUUID();
        String phone = "+1202555" + String.format("%04d", PHONES.incrementAndGet());
        new JdbcAccountStore(source, new SixDigitPinEncoder()).create(id, "Test person", phone, AccountRole.MEMBER, OK_PIN);
        return id.toString();
    }

    private String session(String account, Instant expires, Instant revoked) {
        String id = UUID.randomUUID().toString();
        jdbc.update("INSERT INTO identity_sessions(id,account_id,credential_tag,created_at,expires_at,revoked_at) VALUES (?,?,?,?,?,?)",
            id, account, "a".repeat(64), ts(days(-90)), ts(expires), ts(revoked));
        return id;
    }

    private void token(String session, boolean consumed) {
        String digest = (UUID.randomUUID().toString() + UUID.randomUUID()).replace("-", "");
        jdbc.update("INSERT INTO identity_refresh_tokens(token_digest,session_id,created_at,expires_at,consumed_at) VALUES (?,?,?,?,?)",
            digest, session, ts(days(-90)), ts(days(-90)), consumed ? ts(days(-89)) : null);
    }

    private int count(String fromWhere, Object... arguments) {
        return jdbc.queryForObject("SELECT COUNT(*) FROM " + fromWhere, Integer.class, arguments);
    }
}
