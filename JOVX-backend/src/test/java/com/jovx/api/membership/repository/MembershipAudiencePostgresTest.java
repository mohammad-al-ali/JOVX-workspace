package com.jovx.api.membership.repository;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Who an administration broadcast reaches (owner decision 2026-12-17), on the isolated local PostgreSQL: current
 * members plus the active, not removed family accounts of those holders, and nobody else. Skipped without
 * JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud).
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class MembershipAudiencePostgresTest {
  static final String DATABASE = "jovx_audience_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  JdbcTemplate jdbc;
  MembershipRepository repository;
  String plan;
  static int phone;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_audience_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_audience_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void aPlan() {
    jdbc = new JdbcTemplate(source);
    repository = new MembershipRepository(source);
    jdbc.update("DELETE FROM family_accounts");
    jdbc.update("DELETE FROM members");
    plan = UUID.randomUUID().toString();
    jdbc.update("INSERT INTO membership_plans(id,name_ar,price_amount,currency,duration_months,family_slots,created_at)"
        + " VALUES (?,?,0,'SYP',12,3,?)", plan, "خطة " + plan, Timestamp.from(NOW));
  }

  UUID user(int role, String status) {
    UUID id = UUID.randomUUID();
    jdbc.update("INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,?,?,'$2a$10$hash',?)",
        id.toString(), "+1202555" + String.format("%04d", ++phone), status, "n" + phone, role);
    return id;
  }

  UUID holder(Instant starts, Instant expires, String status) {
    UUID id = user(4, status);
    jdbc.update("INSERT INTO members(account_id,member_number,plan_id,starts_at,expires_at,sold_by,created_at)"
        + " VALUES (?,?,?,?,?,?,?)", id.toString(), "M" + phone, plan, Timestamp.from(starts), Timestamp.from(expires),
        id.toString(), Timestamp.from(NOW));
    return id;
  }

  UUID family(UUID holder, String status, boolean removed) {
    UUID id = user(7, status);
    jdbc.update("INSERT INTO family_accounts(account_id,holder_account_id,request_id,created_at,removed_at)"
        + " VALUES (?,?,?,?,?)", id.toString(), holder.toString(), UUID.randomUUID().toString(), Timestamp.from(NOW),
        removed ? Timestamp.from(NOW) : null);
    return id;
  }

  @Test
  void aBroadcastReachesCurrentHoldersAndTheirActiveFamilyAccountsOnly() {
    Instant past = NOW.minus(30, ChronoUnit.DAYS), future = NOW.plus(30, ChronoUnit.DAYS);
    UUID current = holder(past, future, "ACTIVE");
    UUID reached = family(current, "ACTIVE", false);
    family(current, "ACTIVE", true);
    family(current, "SUSPENDED", false);
    UUID expired = holder(past.minus(60, ChronoUnit.DAYS), past, "ACTIVE");
    family(expired, "ACTIVE", false);
    UUID notYet = holder(future, future.plus(30, ChronoUnit.DAYS), "ACTIVE");
    family(notYet, "ACTIVE", false);
    UUID suspendedHolder = holder(past, future, "SUSPENDED");
    family(suspendedHolder, "ACTIVE", false);

    var broadcast = repository.currentBroadcastAccounts(NOW);

    assertEquals(Set.of(current, reached), Set.copyOf(broadcast));
    assertEquals(2, broadcast.size(), "nobody twice");
  }

  @Test
  void everyOtherAudienceStaysMembersOnly() {
    Instant past = NOW.minus(30, ChronoUnit.DAYS), future = NOW.plus(30, ChronoUnit.DAYS);
    UUID current = holder(past, future, "ACTIVE");
    family(current, "ACTIVE", false);

    assertEquals(List.of(current), repository.currentMemberAccounts(NOW));
  }
}
