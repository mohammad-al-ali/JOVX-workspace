package com.jovx.api.ads.repository;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.core.io.ClassPathResource;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.DataSourceUtils;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The points banner SQL (V45, V47 and {@link PointsBannerRepository}) on the isolated local PostgreSQL used by
 * PartnerJourneyTest: a fresh database migrated from V1, dropped afterwards. While V47 is still a .pending file (the
 * owner applies it), it is run here from that file after the real migrations. Skipped without
 * JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud).
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class PointsBannerPostgresTest {
  static final String DATABASE = "jovx_banner_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static final UUID ACTOR = UUID.randomUUID();
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  PointsBannerRepository repository;
  JdbcTemplate jdbc;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_banner_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
    var pending = new ClassPathResource("db/postgresql/V47__points_banner_audience.sql.pending");
    if (pending.exists()) new TransactionTemplate(new DataSourceTransactionManager(source)).executeWithoutResult(
        s -> ScriptUtils.executeSqlScript(DataSourceUtils.getConnection(source), pending));
    var jdbc = new JdbcTemplate(source);
    jdbc.update(
        "INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,'ACTIVE','Admin','$2a$10$hash',1)",
        ACTOR.toString(), "+12025550999");
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_banner_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void clean() {
    jdbc = new JdbcTemplate(source);
    repository = new PointsBannerRepository(source);
    jdbc.update("DELETE FROM points_banner_events");
    jdbc.update("UPDATE points_banner SET title='',body='',image_key=NULL,enabled=FALSE,audience='ALL',updated_by=NULL");
  }

  @Test
  void theMigrationSeedsOneEmptyOffBannerAndAddsNoPermission() {
    var banner = repository.find();
    assertEquals("", banner.title());
    assertEquals("", banner.text());
    assertNull(banner.imageKey());
    assertFalse(banner.enabled());
    assertEquals(Audience.ALL, banner.audience());
    assertFalse(banner.visible());
    assertNull(banner.updatedBy());
    assertEquals(1, jdbc.queryForObject("SELECT count(*) FROM points_banner", Integer.class));
    assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM permissions WHERE \"key\" LIKE 'points.banner%'", Integer.class));
  }

  @Test
  void saveAndImageAreStoredAndAudited() {
    repository.lock();
    repository.save("عنوان", "نص", true, Audience.ALL, ACTOR, NOW);
    repository.setImage("ads/00000000-0000-0000-0000-00000000b001/x.jpg", ACTOR, NOW);
    repository.audit(ACTOR, "BANNER_SAVED_ON", NOW);
    var banner = repository.find();
    assertEquals("عنوان", banner.title());
    assertEquals("نص", banner.text());
    assertEquals("ads/00000000-0000-0000-0000-00000000b001/x.jpg", banner.imageKey());
    assertTrue(banner.visible());
    assertEquals(ACTOR, banner.updatedBy());
    assertEquals(NOW, banner.updatedAt());
    assertEquals(1, jdbc.queryForObject("SELECT count(*) FROM points_banner_events WHERE actor_id=?", Integer.class,
        ACTOR.toString()));
    for (var audience : Audience.values()) {
      repository.save("عنوان", "نص", true, audience, ACTOR, NOW);
      assertEquals(audience, repository.find().audience());
    }
    assertThrows(DataAccessException.class, () -> jdbc.update("UPDATE points_banner SET audience='OTHERS'"));
    repository.setImage(null, ACTOR, NOW);
    assertNull(repository.find().imageKey());
  }

  @Test
  void theDatabaseKeepsOneRowAndNeverAnEnabledEmptyBanner() {
    assertThrows(DataAccessException.class, () -> jdbc.update(
        "INSERT INTO points_banner(id,updated_at) VALUES (2,now())"));
    assertThrows(DataAccessException.class, () -> repository.save(" ", "نص", true, Audience.ALL, ACTOR, NOW));
    assertThrows(DataAccessException.class, () -> repository.save("عنوان", "", true, Audience.ALL, ACTOR, NOW));
    assertThrows(DataAccessException.class, () -> repository.save("ع".repeat(61), "نص", false, Audience.ALL, ACTOR, NOW));
    assertThrows(DataAccessException.class, () -> repository.save("عنوان", "ن".repeat(141), false, Audience.ALL, ACTOR, NOW));
    repository.save("", "", false, Audience.ALL, ACTOR, NOW);
    assertFalse(repository.find().enabled());
  }
}
