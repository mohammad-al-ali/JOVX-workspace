package com.jovx.api.wallets.repository;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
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
 * The wallet top-up WhatsApp contact (V43 and {@link WalletRepository}) on the isolated local PostgreSQL used by
 * PartnerJourneyTest: a fresh database migrated from V1, dropped afterwards. Skipped without
 * JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud).
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class WalletTopupContactPostgresTest {
  static final String DATABASE = "jovx_wallet_contact_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  static final UUID ACTOR = UUID.randomUUID();
  WalletRepository repository;
  JdbcTemplate jdbc;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_wallet_contact_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
    new JdbcTemplate(source).update(
        "INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,'ACTIVE','Admin','$2a$10$hash',1)",
        ACTOR.toString(), "+12025550999");
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_wallet_contact_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void clean() {
    jdbc = new JdbcTemplate(source);
    repository = new WalletRepository(source);
    jdbc.update("UPDATE wallet_topup_contact SET whatsapp_phone=NULL,updated_by=NULL,updated_at=NULL");
  }

  @Test
  void theMigrationSeedsOneEmptyRow() {
    assertEquals(1, jdbc.queryForObject("SELECT count(*) FROM wallet_topup_contact", Integer.class));
    assertTrue(repository.topupWhatsappPhone().isEmpty());
  }

  @Test
  void theNumberRoundTripsAndRecordsWhoAndWhen() {
    repository.saveTopupWhatsappPhone("+963944123456", ACTOR, NOW);
    assertEquals(Optional.of("+963944123456"), repository.topupWhatsappPhone());
    assertEquals(ACTOR.toString(), jdbc.queryForObject("SELECT updated_by FROM wallet_topup_contact", String.class));
    repository.saveTopupWhatsappPhone("+963944123456", ACTOR, NOW.plusSeconds(1));
    assertEquals(Optional.of("+963944123456"), repository.topupWhatsappPhone());
    repository.saveTopupWhatsappPhone(null, ACTOR, NOW.plusSeconds(2));
    assertTrue(repository.topupWhatsappPhone().isEmpty());
  }

  @Test
  void aNumberThatIsNotE164IsRefusedByTheDatabase() {
    for (String bad : List.of("0944123456", "+0963944123456", "963944123456", "+963 944"))
      assertThrows(org.springframework.dao.DataIntegrityViolationException.class,
          () -> repository.saveTopupWhatsappPhone(bad, ACTOR, NOW), bad);
  }

  @Test
  void aSecondRowIsRefused() {
    assertThrows(org.springframework.dao.DataIntegrityViolationException.class,
        () -> jdbc.update("INSERT INTO wallet_topup_contact(id) VALUES (2)"));
  }
}
