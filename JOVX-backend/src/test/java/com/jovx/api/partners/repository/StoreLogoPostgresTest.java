package com.jovx.api.partners.repository;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.partners.api.StoreLogoReviewed;
import com.jovx.api.partners.model.PartnerModels.StoreData;
import com.jovx.api.partners.service.StoreLogoService;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.AdministrationAccess;
import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.*;
import javax.imageio.ImageIO;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The store logo and links SQL (V46) on the isolated local PostgreSQL used by PartnerJourneyTest: a fresh database
 * migrated from V1 and dropped afterwards. V46 is delivered as {@code V46__store_logo_social.sql.pending}, which Flyway
 * does not see, so this test applies that file itself after the migration unless the owner has already renamed and
 * applied it. Skipped without JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud).
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class StoreLogoPostgresTest {
  static final String DATABASE = "jovx_store_logo_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static JdbcTemplate server, jdbc;
  static DriverManagerDataSource source;
  static boolean created;
  static PartnerRepository repository;
  static UUID partner = UUID.randomUUID(), account = UUID.randomUUID(), category = UUID.randomUUID(),
      city = UUID.randomUUID(), address;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_store_logo_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
    jdbc = new JdbcTemplate(source);
    if (jdbc.queryForObject("SELECT count(*) FROM information_schema.columns WHERE table_name='partner_stores'"
        + " AND column_name='logo_review_status'", Integer.class) == 0) {
      try (var in = StoreLogoPostgresTest.class.getResourceAsStream("/db/postgresql/V46__store_logo_social.sql.pending")) {
        jdbc.execute(new String(Objects.requireNonNull(in).readAllBytes(), StandardCharsets.UTF_8));
      }
    }
    repository = new PartnerRepository(source);
    jdbc.update("INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,'ACTIVE','Owner','$2a$10$hash',1)",
        account.toString(), "+12025550998");
    jdbc.update("INSERT INTO categories(id,name) VALUES (?,?)", category.toString(), "مطاعم");
    jdbc.update("INSERT INTO cities(id,name) VALUES (?,?)", city.toString(), "دمشق");
    address = repository.saveAddress(city, "المزة").id();
    repository.insertOwner(partner, account, BigDecimal.TEN, null);
    repository.activateRegistration(partner);
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_store_logo_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  static StoreData data(String name, String instagram, String facebook, String website) {
    return new StoreData(name, category, city, address, null, null, null, null, null, instagram, facebook, website);
  }

  UUID store(String name) {
    UUID id = UUID.randomUUID();
    repository.insertStore(id, partner, data(name, null, null, null), "ACTIVE", NOW);
    return id;
  }

  String column(UUID store, String column) {
    return jdbc.queryForObject("SELECT " + column + " FROM partner_stores WHERE id=?", String.class, store.toString());
  }

  // ---- links ----

  @Test
  void aNewStoreKeepsItsLinksAndAnEditKeepsClearsOrReplacesEach() {
    UUID id = UUID.randomUUID();
    repository.insertStore(id, partner, data("روابط", "https://instagram.com/a", "", null), "ACTIVE", NOW);
    assertEquals("https://instagram.com/a", column(id, "instagram_url"));
    assertNull(column(id, "facebook_url"), "an empty link is stored as none");
    assertNull(column(id, "website_url"));

    repository.updateStore(id, data("روابط", null, "https://fb.me/a", ""));
    assertEquals("https://instagram.com/a", column(id, "instagram_url"), "not sent: kept");
    assertEquals("https://fb.me/a", column(id, "facebook_url"));
    assertNull(column(id, "website_url"));
    repository.updateStore(id, data("روابط", "", "https://facebook.com/b", "https://shop.com"));
    assertNull(column(id, "instagram_url"), "empty: cleared");
    assertEquals("https://facebook.com/b", column(id, "facebook_url"));
    assertEquals("https://shop.com", column(id, "website_url"));

    var detail = repository.storeDetails(partner).stream().filter(d -> d.id().equals(id)).findFirst().orElseThrow();
    assertEquals("https://shop.com", detail.websiteUrl());
    assertEquals("NONE", detail.logoReviewStatus());
    assertNull(detail.logoUrl());
  }

  @Test
  void theDirectoryReadsTheApprovedLogoAndTheLinksAndNeverThePendingLogo() {
    UUID id = UUID.randomUUID();
    repository.insertStore(id, partner, data("دليل", "https://instagram.com/d", null, "https://d.com"), "ACTIVE", NOW);
    String approved = "store-logos/" + id + "/" + UUID.randomUUID() + ".jpg";
    String pending = "store-logos/" + id + "/" + UUID.randomUUID() + ".jpg";
    jdbc.update("UPDATE partner_stores SET logo_key=? WHERE id=?", approved, id.toString());
    repository.submitLogo(id, pending, NOW);
    var row = repository.directoryRow(id).orElseThrow();
    assertEquals(approved, row.logoKey());
    assertEquals("https://instagram.com/d", row.instagramUrl());
    assertNull(row.facebookUrl());
    assertEquals("https://d.com", row.websiteUrl());
    assertTrue(repository.directoryRows(null, null, null, Set.of()).stream()
        .noneMatch(r -> pending.equals(r.logoKey())));
    var flat = repository.publicDirectory(null).stream().filter(s -> s.id().equals(id)).findFirst().orElseThrow();
    assertEquals(approved, flat.logoUrl());
    assertEquals("https://d.com", flat.websiteUrl());
  }

  // ---- constraints ----

  @Test
  void theDatabaseRefusesStatesThatBreakTheLogoRules() {
    UUID id = store("قيود");
    var bad = org.springframework.dao.DataIntegrityViolationException.class;
    assertThrows(bad, () -> jdbc.update("UPDATE partner_stores SET logo_review_status='PENDING' WHERE id=?", id.toString()));
    assertThrows(bad, () -> jdbc.update("UPDATE partner_stores SET pending_logo_key='k' WHERE id=?", id.toString()));
    assertThrows(bad, () -> jdbc.update("UPDATE partner_stores SET logo_review_status='REJECTED' WHERE id=?", id.toString()));
    assertThrows(bad, () -> jdbc.update("UPDATE partner_stores SET logo_review_reason='r' WHERE id=?", id.toString()));
    assertThrows(bad, () -> jdbc.update("UPDATE partner_stores SET logo_review_status='MAYBE' WHERE id=?", id.toString()));
    for (String link : List.of("javascript:alert(1)", "ftp://x.com", "instagram.com/a"))
      assertThrows(bad, () -> jdbc.update("UPDATE partner_stores SET website_url=? WHERE id=?", link, id.toString()));
    assertThrows(bad, () ->
        jdbc.update("UPDATE partner_stores SET website_url=? WHERE id=?", "https://x.com/" + "a".repeat(300), id.toString()));
    assertEquals("NONE", column(id, "logo_review_status"));
  }

  @Test
  void theListFilterFindsPartnersWithAStoreInThatLogoState() {
    UUID id = store("طابور");
    assertTrue(repository.ownerPage(null, List.of(), null, "PENDING", 0, 100).stream().noneMatch(o -> o.id().equals(partner)));
    repository.submitLogo(id, "store-logos/" + id + "/" + UUID.randomUUID() + ".jpg", NOW);
    assertTrue(repository.ownerPage(null, List.of(), null, "PENDING", 0, 100).stream().anyMatch(o -> o.id().equals(partner)));
    assertTrue(repository.ownerPage(null, List.of(), "ACTIVE", "PENDING", 0, 100).stream().anyMatch(o -> o.id().equals(partner)));
    assertTrue(repository.ownerPage(null, List.of(), "SUSPENDED", "PENDING", 0, 100).isEmpty());
    repository.setLogoState(id, null, null, "NONE", null, NOW);
    jdbc.update("UPDATE partner_stores SET logo_review_status='NONE' WHERE partner_id=?", partner.toString());
    assertTrue(repository.ownerPage(null, List.of(), null, "PENDING", 0, 100).isEmpty());
  }

  // ---- the whole flow on the real repository ----

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(40, 40, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  @Test
  void submitApproveReplaceRefuseAndRemoveOnTheRealRows() throws Exception {
    UUID id = store("تدفق");
    var images = mock(ImageStore.class);
    when(images.configured()).thenReturn(true);
    when(images.publicUrl(anyString())).thenAnswer(i -> "https://cdn.test/" + i.getArgument(0));
    var deletions = mock(ObjectDeletions.class);
    var events = mock(ApplicationEventPublisher.class);
    var service = new StoreLogoService(repository, mock(ActorAccess.class), mock(AdministrationAccess.class), images,
        new ImageProcessor(), deletions, events, new TransactionTemplate(new JdbcTransactionManager(source)),
        Clock.fixed(NOW, ZoneOffset.UTC));
    var session = UUID.randomUUID();

    var first = service.submit(account, session, id, png());
    assertEquals("PENDING", first.logoReviewStatus());
    assertNull(first.logoUrl());
    String firstKey = column(id, "pending_logo_key");
    assertTrue(firstKey.startsWith("store-logos/" + id + "/"));
    assertNull(column(id, "logo_key"));
    assertEquals("PENDING", column(id, "logo_review_status"));

    var approved = service.approve(account, session, partner, id);
    assertEquals("https://cdn.test/" + firstKey, approved.logoUrl());
    assertEquals(firstKey, column(id, "logo_key"));
    assertNull(column(id, "pending_logo_key"));
    assertEquals("APPROVED", column(id, "logo_review_status"));
    verify(events).publishEvent(new StoreLogoReviewed(account, id, "تدفق", true, null));

    service.submit(account, session, id, png());
    String secondKey = column(id, "pending_logo_key");
    assertEquals(firstKey, column(id, "logo_key"), "the approved logo stays until the new one is approved");
    var refused = service.reject(account, session, partner, id, "غير مناسب");
    assertEquals("REJECTED", refused.logoReviewStatus());
    assertEquals("غير مناسب", column(id, "logo_review_reason"));
    assertNull(column(id, "pending_logo_key"));
    assertEquals(firstKey, column(id, "logo_key"));
    verify(deletions).schedule(eq(secondKey), any());
    verify(events).publishEvent(new StoreLogoReviewed(account, id, "تدفق", false, "غير مناسب"));

    service.submit(account, session, id, png());
    assertNull(column(id, "logo_review_reason"), "a new submission clears the refusal");
    String thirdKey = column(id, "pending_logo_key");
    service.approve(account, session, partner, id);
    assertEquals(thirdKey, column(id, "logo_key"));
    verify(deletions).schedule(eq(firstKey), any());

    var removed = service.remove(account, session, id);
    assertNull(removed.logoUrl());
    assertNull(column(id, "logo_key"));
    assertEquals("NONE", column(id, "logo_review_status"));
    verify(deletions).schedule(eq(thirdKey), any());
  }
}

