package com.jovx.api.sales.repository;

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
import org.springframework.jdbc.core.ConnectionCallback;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * The points each family account's purchases gave the holder (owner decision 2026-12-20), on the isolated local
 * PostgreSQL. Skipped without JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud).
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class FamilyPointsPostgresTest {
  static final String DATABASE = "jovx_family_points_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  JdbcTemplate jdbc;
  SalesRepository repository;
  final UUID holder = UUID.randomUUID(), otherHolder = UUID.randomUUID();
  final UUID sara = UUID.randomUUID(), omar = UUID.randomUUID(), lina = UUID.randomUUID();

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_family_points_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_family_points_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void clean() {
    jdbc = new JdbcTemplate(source);
    repository = new SalesRepository(source);
    jdbc.update("DELETE FROM sales");
  }

  /** Rows of the tables a sale points to are not the subject here: the foreign keys are off for this insert. */
  void sale(UUID member, UUID buyer, long points, String status) {
    jdbc.execute((ConnectionCallback<Void>) c -> {
      try (var st = c.createStatement()) {
        st.execute("SET session_replication_role = replica");
      }
      try (var ps = c.prepareStatement("INSERT INTO sales(id,request_id,request_digest,partner_id,store_id,member_account_id,"
          + "card_id,scan_id,kind,gross_amount,discount_amount,net_amount,discount_percent,points,seller_id,created_at,buyer_account_id,status,cancelled_at)"
          + " VALUES (?,?,'d',?,?,?,?,?,'FREE',1000,100,900,10.00,?,?,?,?,?,?)")) {
        int i = 0;
        ps.setString(++i, UUID.randomUUID().toString());
        ps.setString(++i, UUID.randomUUID().toString());
        ps.setString(++i, UUID.randomUUID().toString());
        ps.setString(++i, UUID.randomUUID().toString());
        ps.setString(++i, member.toString());
        ps.setString(++i, UUID.randomUUID().toString());
        ps.setString(++i, UUID.randomUUID().toString());
        ps.setLong(++i, points);
        ps.setString(++i, UUID.randomUUID().toString());
        ps.setTimestamp(++i, Timestamp.from(NOW));
        ps.setString(++i, buyer == null ? null : buyer.toString());
        ps.setString(++i, status);
        ps.setTimestamp(++i, status.equals("CANCELLED") ? Timestamp.from(NOW) : null);
        ps.executeUpdate();
      }
      return null;
    });
  }

  @Test
  void aMemberWithoutPurchasesIsAbsent() {
    assertEquals(Map.of(), repository.pointsByBuyer(holder, List.of(sara, omar)));
  }

  @Test
  void severalPurchasesAreSummedPerMemberInOneRead() {
    sale(holder, sara, 40, "COMPLETED");
    sale(holder, sara, 25, "COMPLETED");
    sale(holder, omar, 7, "COMPLETED");

    assertEquals(Map.of(sara, 65L, omar, 7L), repository.pointsByBuyer(holder, List.of(sara, omar)));
  }

  @Test
  void aCancelledSaleIsNotCounted() {
    sale(holder, sara, 40, "COMPLETED");
    sale(holder, sara, 90, "CANCELLED");

    assertEquals(Map.of(sara, 40L), repository.pointsByBuyer(holder, List.of(sara)));
  }

  @Test
  void theHoldersOwnPurchasesBelongToNoMember() {
    sale(holder, null, 500, "COMPLETED");
    sale(holder, sara, 10, "COMPLETED");

    assertEquals(Map.of(sara, 10L), repository.pointsByBuyer(holder, List.of(sara, omar)));
  }

  @Test
  void onlyTheAskedAccountsAreAnsweredSoARemovedOneIsLeftOut() {
    sale(holder, sara, 10, "COMPLETED");
    sale(holder, lina, 99, "COMPLETED");

    assertEquals(Map.of(sara, 10L), repository.pointsByBuyer(holder, List.of(sara)));
  }

  @Test
  void anotherHoldersSalesAreNeverMixedIn() {
    sale(holder, sara, 10, "COMPLETED");
    sale(otherHolder, sara, 1000, "COMPLETED");
    sale(otherHolder, omar, 5, "COMPLETED");

    assertEquals(Map.of(sara, 10L), repository.pointsByBuyer(holder, List.of(sara, omar)));
    assertEquals(Map.of(omar, 5L, sara, 1000L), repository.pointsByBuyer(otherHolder, List.of(sara, omar)));
  }
}
