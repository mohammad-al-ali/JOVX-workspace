package com.jovx.api.ads.repository;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.ads.model.AdModels.*;
import java.nio.charset.StandardCharsets;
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
 * The ads SQL (V34 and {@link AdsRepository}) on the isolated local PostgreSQL used by PartnerJourneyTest: a fresh
 * database migrated from V1, dropped afterwards. Skipped without JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud).
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class AdsPostgresTest {
  static final String DATABASE = "jovx_ads_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  static final UUID ACTOR = UUID.randomUUID();
  AdsRepository repository;
  JdbcTemplate jdbc;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_ads_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
    // V49 stays .pending until the owner renames it; apply it here while it does.
    try (var pending = AdsPostgresTest.class.getResourceAsStream("/db/postgresql/V49__points_ad_placement.sql.pending")) {
      if (pending != null) new JdbcTemplate(source).execute(new String(pending.readAllBytes(), StandardCharsets.UTF_8));
    }
    new JdbcTemplate(source).update(
        "INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,'ACTIVE','Admin','$2a$10$hash',1)",
        ACTOR.toString(), "+12025550999");
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_ads_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void clean() {
    jdbc = new JdbcTemplate(source);
    repository = new AdsRepository(source);
    for (String table : List.of("ad_admin_events", "ad_daily_counts", "ad_event_receipts", "ad_campaign_placements",
        "ad_campaigns"))
      jdbc.update("DELETE FROM " + table);
    jdbc.update("UPDATE ad_placements SET enabled=TRUE,updated_by=NULL");
  }

  Campaign campaign(String image, CampaignStatus status, Instant start, Instant end, Placement... placements) {
    return new Campaign(UUID.randomUUID(), UUID.randomUUID(), "عرض", null, image, DestinationType.NONE, null, start, end,
        10, status, Set.of(placements), ACTOR, NOW, NOW);
  }

  @Test
  void theMigrationSeedsThePlacesAndThePermission() {
    assertEquals("ADMIN", jdbc.queryForObject("SELECT level FROM permissions WHERE id=47 AND \"key\"='ads.manage'",
        String.class));
    var places = repository.placements(NOW);
    assertEquals(List.of(Placement.HOME_TOP, Placement.PARTNERS_LIST, Placement.POINTS_TOP, Placement.STORE_TOP),
        places.stream().map(PlacementState::code).toList());
    assertTrue(places.stream().allMatch(PlacementState::enabled));
  }

  @Test
  void aCampaignRoundTripsWithItsPlacesAndIsFoundByRequest() {
    var c = new Campaign(UUID.randomUUID(), UUID.randomUUID(), "عرض", "سطر", null, DestinationType.PRODUCT,
        UUID.randomUUID(), NOW.minusSeconds(5), NOW.plus(Duration.ofDays(3)), 77, CampaignStatus.ACTIVE,
        Set.of(Placement.STORE_TOP, Placement.HOME_TOP), ACTOR, NOW, NOW);
    repository.insert(c);
    assertEquals(c, repository.campaign(c.id()).orElseThrow());
    assertEquals(c, repository.byRequest(c.requestId()).orElseThrow());
    assertEquals(c, repository.lock(c.id()).orElseThrow());
    var draft = new CampaignDraft("جديد", null, DestinationType.NONE, null, Set.of(Placement.PARTNERS_LIST), NOW,
        NOW.plusSeconds(60), 3);
    repository.update(c.id(), draft, NOW.plusSeconds(1));
    var updated = repository.campaign(c.id()).orElseThrow();
    assertEquals("جديد", updated.title());
    assertEquals(Set.of(Placement.PARTNERS_LIST), updated.placements());
    assertNull(updated.destinationId());
    assertThrows(org.springframework.dao.DataIntegrityViolationException.class, () -> repository.insert(
        new Campaign(UUID.randomUUID(), UUID.randomUUID(), " ", null, null, DestinationType.NONE, null, NOW,
            NOW.plusSeconds(1), 1, CampaignStatus.ACTIVE, Set.of(Placement.HOME_TOP), ACTOR, NOW, NOW)));
  }

  @Test
  void onlyActiveCampaignsWithAnImageInsideTheirWindowInAnEnabledPlaceAreInForce() {
    var live = campaign("ads/a.jpg", CampaignStatus.ACTIVE, NOW.minusSeconds(60), NOW.plusSeconds(60),
        Placement.HOME_TOP, Placement.STORE_TOP);
    var startsNow = campaign("ads/b.jpg", CampaignStatus.ACTIVE, NOW, NOW.plusSeconds(60), Placement.HOME_TOP);
    var endsNow = campaign("ads/c.jpg", CampaignStatus.ACTIVE, NOW.minusSeconds(60), NOW, Placement.HOME_TOP);
    var noImage = campaign(null, CampaignStatus.ACTIVE, NOW.minusSeconds(60), NOW.plusSeconds(60), Placement.HOME_TOP);
    var paused = campaign("ads/d.jpg", CampaignStatus.PAUSED, NOW.minusSeconds(60), NOW.plusSeconds(60), Placement.HOME_TOP);
    for (var c : List.of(live, startsNow, endsNow, noImage, paused)) repository.insert(c);
    assertEquals(Set.of(live.id(), startsNow.id()),
        repository.inForce(Placement.HOME_TOP, NOW).stream().map(Campaign::id).collect(java.util.stream.Collectors.toSet()));
    assertEquals(List.of(live.id()), repository.inForce(Placement.STORE_TOP, NOW).stream().map(Campaign::id).toList());
    assertEquals(2, repository.placements(NOW).stream().filter(p -> p.code() == Placement.HOME_TOP).findFirst()
        .orElseThrow().campaignsInForce());

    assertEquals(Optional.of(true), repository.lockPlacement(Placement.HOME_TOP));
    assertEquals(Optional.of(Audience.ALL), repository.audience(Placement.POINTS_TOP));
    repository.setAudience(Placement.POINTS_TOP, Audience.FAMILY, ACTOR, NOW);
    assertEquals(Optional.of(Audience.FAMILY), repository.audience(Placement.POINTS_TOP));
    // Only the points place may be narrowed, whatever the code asks.
    assertThrows(RuntimeException.class,
        () -> repository.setAudience(Placement.HOME_TOP, Audience.HOLDER, ACTOR, NOW));
    repository.setPlacement(Placement.HOME_TOP, false, ACTOR, NOW);
    assertEquals(List.of(), repository.inForce(Placement.HOME_TOP, NOW));
    assertEquals(1, repository.inForce(Placement.STORE_TOP, NOW).size());
  }

  @Test
  void eventsAreCountedPerDayOnceperEventIdAndPagedListsFilter() {
    var c = campaign("ads/a.jpg", CampaignStatus.ACTIVE, NOW.minusSeconds(60), NOW.plusSeconds(60), Placement.HOME_TOP);
    repository.insert(c);
    var event = UUID.randomUUID();
    assertTrue(repository.recordReceipt(event, NOW));
    assertFalse(repository.recordReceipt(event, NOW));
    var day = LocalDate.of(2026, 12, 4);
    repository.count(c.id(), Placement.HOME_TOP, day, EventType.VIEW);
    repository.count(c.id(), Placement.HOME_TOP, day, EventType.VIEW);
    repository.count(c.id(), Placement.HOME_TOP, day, EventType.CLICK);
    repository.count(c.id(), Placement.HOME_TOP, day.plusDays(1), EventType.VIEW);
    assertEquals(List.of(new DailyCount(day, Placement.HOME_TOP, 2, 1), new DailyCount(day.plusDays(1), Placement.HOME_TOP, 1, 0)),
        repository.counts(c.id(), day, day.plusDays(1)));
    assertEquals(1, repository.counts(c.id(), day, day).size());
    assertEquals(0, repository.deleteReceiptsBefore(NOW));
    assertEquals(1, repository.deleteReceiptsBefore(NOW.plusSeconds(1)));

    var paused = campaign("ads/b.jpg", CampaignStatus.PAUSED, NOW, NOW.plusSeconds(60), Placement.STORE_TOP);
    repository.insert(paused);
    assertEquals(2, repository.page(null, null, 0, 20).total());
    assertEquals(List.of(paused.id()), repository.page(CampaignStatus.PAUSED, null, 0, 20).items().stream().map(Campaign::id).toList());
    assertEquals(List.of(c.id()), repository.page(null, Placement.HOME_TOP, 0, 20).items().stream().map(Campaign::id).toList());
    assertEquals(1, repository.page(null, null, 1, 20).items().size());

    repository.setStatus(c.id(), CampaignStatus.ARCHIVED, NOW);
    repository.setImage(c.id(), "ads/new.jpg", NOW);
    var stored = repository.campaign(c.id()).orElseThrow();
    assertEquals(CampaignStatus.ARCHIVED, stored.status());
    assertEquals("ads/new.jpg", stored.imageKey());
    repository.audit(c.id(), null, ACTOR, "CAMPAIGN_ARCHIVED", NOW);
    repository.audit(null, Placement.HOME_TOP, ACTOR, "PLACEMENT_DISABLED", NOW);
    assertEquals(2, jdbc.queryForObject("SELECT count(*) FROM ad_admin_events", Integer.class));
  }
}
