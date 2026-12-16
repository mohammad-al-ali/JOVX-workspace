package com.jovx.api.partners.repository;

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
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * V41 (one store per partner, owner decisions 2026-12-16) on the isolated local PostgreSQL used by PartnerJourneyTest:
 * a fresh database is migrated to V40, filled with a partner that has two stores (and everything that hangs on the
 * newer one), then migrated to the latest version. Skipped without JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE.
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class PartnerSingleStorePostgresTest {
  static final String DATABASE = "jovx_single_store_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  static JdbcTemplate jdbc;

  static final Instant T0 = Instant.parse("2026-01-01T10:00:00Z");
  static final String CITY = id(), ADDRESS = id(), CATEGORY = id(), PRODUCT_CATEGORY = "7f0b1c1e-0001-4a00-8000-000000000001";
  static final String ADMIN = id(), OWNER_A = id(), OWNER_B = id(), MEMBER = id(), STAFF = id(), CARD = id();
  static final String PARTNER_A = id(), PARTNER_B = id();
  static final String STORE_A1 = id(), STORE_A2 = id(), STORE_B1 = id();
  static final String PRODUCT_A1 = id(), PRODUCT_A2 = id();
  static final String SCAN_A1 = id(), SCAN_A2 = id(), SALE_A1 = id(), SALE_A2 = id();
  static final String CAMPAIGN = id();

  static String id() {
    return UUID.randomUUID().toString();
  }

  static Timestamp at(int minutes) {
    return Timestamp.from(T0.plus(minutes, ChronoUnit.MINUTES));
  }

  static Flyway flyway(String target) {
    return Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql")
        .target(target).load();
  }

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_single_store_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    jdbc = new JdbcTemplate(source);
    flyway("40").migrate();
    seed();
    flyway("latest").migrate();
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_single_store_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  static void user(String id, String phone) {
    jdbc.update("INSERT INTO users(id,phone_e164,status,name,pin_hash,role_id) VALUES (?,?,'ACTIVE','x','$2a$10$hash123',1)",
        id, phone);
  }

  static void store(String id, String partner, String name, int created, String logo) {
    jdbc.update("INSERT INTO partner_stores(id,partner_id,name,category_id,city_id,address_id,logo_key,status,created_at)"
        + " VALUES (?,?,?,?,?,?,?,'ACTIVE',?)", id, partner, name, CATEGORY, CITY, ADDRESS, logo, at(created));
  }

  static void product(String id, String partner, String store) {
    jdbc.update("INSERT INTO products(id,request_id,store_id,partner_id,category_id,name,price_amount,points,review_status,"
        + "created_by,created_at,updated_at) VALUES (?,?,?,?,?,'p',100,10,'APPROVED',?,?,?)",
        id, id(), store, partner, PRODUCT_CATEGORY, ADMIN, at(1), at(1));
  }

  static void scanAndSale(String scan, String sale, String partner, String store, String product, int points) {
    jdbc.update("INSERT INTO sale_scans(id,partner_id,store_id,member_account_id,card_id,method,scanned_by,created_at,expires_at)"
        + " VALUES (?,?,?,?,?,'QR',?,?,?)", scan, partner, store, MEMBER, CARD, STAFF, at(5), at(10));
    jdbc.update("INSERT INTO sales(id,request_id,request_digest,partner_id,store_id,member_account_id,card_id,scan_id,kind,"
        + "gross_amount,discount_amount,net_amount,points,seller_id,created_at) VALUES (?,?,?,?,?,?,?,?,'PRODUCTS',100,0,100,?,?,?)",
        sale, id(), "a".repeat(64), partner, store, MEMBER, CARD, scan, points, STAFF, at(6));
    jdbc.update("INSERT INTO sale_lines(sale_id,line_no,product_id,name,unit_price,unit_member_price,unit_points,quantity)"
        + " VALUES (?,1,?,'p',100,100,?,1)", sale, product, points);
  }

  static void seed() {
    jdbc.update("INSERT INTO cities(id,name) VALUES (?,'c')", CITY);
    jdbc.update("INSERT INTO addresses(id,city_id,name) VALUES (?,?,'a')", ADDRESS, CITY);
    jdbc.update("INSERT INTO categories(id,name) VALUES (?,'k')", CATEGORY);
    user(ADMIN, "+12025550001");
    user(OWNER_A, "+12025550002");
    user(OWNER_B, "+12025550003");
    user(MEMBER, "+12025550004");
    user(STAFF, "+12025550005");
    jdbc.update("INSERT INTO partner_owners(id,account_id,minimum_discount_percent,status) VALUES (?,?,10,'ACTIVE'),(?,?,10,'ACTIVE')",
        PARTNER_A, OWNER_A, PARTNER_B, OWNER_B);
    // The partner with two stores keeps A1, the older one.
    store(STORE_A2, PARTNER_A, "newer", 20, "logos/a2.png");
    store(STORE_A1, PARTNER_A, "older", 10, null);
    store(STORE_B1, PARTNER_B, "only", 5, null);
    jdbc.update("INSERT INTO partner_store_hours(store_id,weekday,closed) VALUES (?,1,TRUE)", STORE_A2);
    product(PRODUCT_A1, PARTNER_A, STORE_A1);
    product(PRODUCT_A2, PARTNER_A, STORE_A2);
    jdbc.update("INSERT INTO product_images(id,product_id,position,object_key,content_type,size_bytes,created_at)"
        + " VALUES (?,?,0,'products/a2.jpg','image/jpeg',10,?)", id(), PRODUCT_A2, at(1));
    jdbc.update("INSERT INTO product_events(id,product_id,actor_id,action,created_at) VALUES (?,?,?,'CREATED',?)",
        id(), PRODUCT_A2, ADMIN, at(1));
    jdbc.update("INSERT INTO product_favourites(account_id,product_id,created_at) VALUES (?,?,?),(?,?,?)",
        MEMBER, PRODUCT_A2, at(2), MEMBER, PRODUCT_A1, at(2));
    jdbc.update("INSERT INTO partner_employees(user_id,related_id) VALUES (?,?)", STAFF, PARTNER_A);
    jdbc.update("INSERT INTO partner_employee_stores(user_id,store_id) VALUES (?,?)", STAFF, STORE_A2);
    jdbc.update("INSERT INTO member_cards(id,code,batch_label,status,registered_by,registered_at)"
        + " VALUES (?,'CARD0001','b','IN_STOCK',?,?)", CARD, ADMIN, at(1));
    scanAndSale(SCAN_A1, SALE_A1, PARTNER_A, STORE_A1, PRODUCT_A1, 20);
    scanAndSale(SCAN_A2, SALE_A2, PARTNER_A, STORE_A2, PRODUCT_A2, 30);
    jdbc.update("INSERT INTO sale_cancellations(id,sale_id,requested_by,requested_at,expires_at,status)"
        + " VALUES (?,?,?,?,?,'PENDING')", id(), SALE_A2, STAFF, at(7), at(8));

    // Member points: +50 gift, +30 sale of the deleted store, +20 sale that stays.
    jdbc.update("INSERT INTO points_accounts(member_account_id,balance,updated_at) VALUES (?,100,?)", MEMBER, at(9));
    ledger("points_ledger", "member_account_id", MEMBER, 50, 50, "GIFT", null, 1);
    ledger("points_ledger", "member_account_id", MEMBER, 30, 80, "SALE", SALE_A2, 2);
    ledger("points_ledger", "member_account_id", MEMBER, 20, 100, "SALE", SALE_A1, 3);
    // Partner wallet: +1000 top-up, then the two sales take 30 and 20.
    jdbc.update("INSERT INTO partner_wallets(partner_id,balance,held,updated_at) VALUES (?,950,0,?)", PARTNER_A, at(9));
    ledger("wallet_ledger", "partner_id", PARTNER_A, 1000, 1000, "DIRECT_TOPUP", null, 1);
    ledger("wallet_ledger", "partner_id", PARTNER_A, -30, 970, "SALE_POINTS", SALE_A2, 2);
    ledger("wallet_ledger", "partner_id", PARTNER_A, -20, 950, "SALE_POINTS", SALE_A1, 3);

    jdbc.update("INSERT INTO ad_campaigns(id,request_id,title,destination_type,destination_id,starts_at,ends_at,priority,status,"
        + "created_by,created_at,updated_at) VALUES (?,?,'t','PRODUCT',?,?,?,10,'ACTIVE',?,?,?)",
        CAMPAIGN, id(), PRODUCT_A2, at(0), at(100000), ADMIN, at(0), at(0));
  }

  static void ledger(String table, String ownerColumn, String owner, long delta, long after, String kind, String reference, int minute) {
    boolean wallet = table.equals("wallet_ledger");
    jdbc.update("INSERT INTO " + table + "(id," + ownerColumn + ",delta,balance_after,kind,reference_id,"
        + (wallet ? "actor_id," : "") + "created_at) VALUES (?,?,?,?,?,?," + (wallet ? "?," : "") + "?)",
        wallet ? new Object[] {id(), owner, delta, after, kind, reference, ADMIN, at(minute)}
            : new Object[] {id(), owner, delta, after, kind, reference, at(minute)});
  }

  static int count(String sql, Object... args) {
    return jdbc.queryForObject(sql, Integer.class, args);
  }

  @Test
  void theNewestStoreOfAPartnerGoesAndTheOldestStays() {
    assertEquals(List.of(STORE_A1), jdbc.queryForList("SELECT id FROM partner_stores WHERE partner_id=?", String.class, PARTNER_A));
    assertEquals(List.of(STORE_B1), jdbc.queryForList("SELECT id FROM partner_stores WHERE partner_id=?", String.class, PARTNER_B));
    assertEquals(0, count("SELECT COUNT(*) FROM partner_store_hours WHERE store_id=?", STORE_A2));
  }

  @Test
  void productsSalesScansCancellationsAndLinksOfTheDeletedStoreGoWithIt() {
    assertEquals(0, count("SELECT COUNT(*) FROM products WHERE id=?", PRODUCT_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM product_images WHERE product_id=?", PRODUCT_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM product_events WHERE product_id=?", PRODUCT_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM product_favourites WHERE product_id=?", PRODUCT_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM sales WHERE id=?", SALE_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM sale_lines WHERE sale_id=?", SALE_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM sale_scans WHERE id=?", SCAN_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM sale_cancellations WHERE sale_id=?", SALE_A2));
    // What belongs to the kept store is untouched.
    assertEquals(1, count("SELECT COUNT(*) FROM products WHERE id=?", PRODUCT_A1));
    assertEquals(1, count("SELECT COUNT(*) FROM sales WHERE id=?", SALE_A1));
    assertEquals(1, count("SELECT COUNT(*) FROM sale_scans WHERE id=?", SCAN_A1));
    assertEquals(1, count("SELECT COUNT(*) FROM product_favourites WHERE product_id=?", PRODUCT_A1));
  }

  @Test
  void anEmployeeOfOnlyTheDeletedStoreIsLeftWithNoStore() {
    assertEquals(List.of(), jdbc.queryForList("SELECT store_id FROM partner_employee_stores WHERE user_id=?", String.class, STAFF));
    assertEquals(1, count("SELECT COUNT(*) FROM partner_employees WHERE user_id=?", STAFF));
  }

  @Test
  void pointsAndWalletMovementsOfTheDeletedSaleGoAndBalancesAreRecomputed() {
    assertEquals(0, count("SELECT COUNT(*) FROM points_ledger WHERE reference_id=?", SALE_A2));
    assertEquals(0, count("SELECT COUNT(*) FROM wallet_ledger WHERE reference_id=?", SALE_A2));
    assertEquals(List.of(50L, 70L), jdbc.queryForList(
        "SELECT balance_after FROM points_ledger WHERE member_account_id=? ORDER BY created_at,id", Long.class, MEMBER));
    assertEquals(70L, jdbc.queryForObject("SELECT balance FROM points_accounts WHERE member_account_id=?", Long.class, MEMBER));
    assertEquals(List.of(1000L, 980L), jdbc.queryForList(
        "SELECT balance_after FROM wallet_ledger WHERE partner_id=? ORDER BY created_at,id", Long.class, PARTNER_A));
    assertEquals(980L, jdbc.queryForObject("SELECT balance FROM partner_wallets WHERE partner_id=?", Long.class, PARTNER_A));
  }

  @Test
  void storedFilesAreQueuedAndAnAdForTheDeletedProductIsArchived() {
    assertEquals(2, count("SELECT COUNT(*) FROM pending_object_deletions WHERE object_key IN ('products/a2.jpg','logos/a2.png')"));
    var ad = jdbc.queryForMap("SELECT destination_type,destination_id,status FROM ad_campaigns WHERE id=?", CAMPAIGN);
    assertEquals("NONE", ad.get("destination_type"));
    assertNull(ad.get("destination_id"));
    assertEquals("ARCHIVED", ad.get("status"));
  }

  @Test
  void aPartnerCannotHaveASecondStore() {
    assertThrows(DataIntegrityViolationException.class, () -> store(id(), PARTNER_B, "second", 30, null));
  }

  @Test
  void aSaleOrScanCannotNameAStoreOfAnotherPartner() {
    // The store belongs to partner B; the scan and the sale say partner A.
    assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
        "INSERT INTO sale_scans(id,partner_id,store_id,member_account_id,card_id,method,scanned_by,created_at,expires_at)"
            + " VALUES (?,?,?,?,?,'QR',?,?,?)", id(), PARTNER_A, STORE_B1, MEMBER, CARD, STAFF, at(5), at(10)));
    assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
        "INSERT INTO sales(id,request_id,request_digest,partner_id,store_id,member_account_id,card_id,scan_id,kind,"
            + "gross_amount,discount_amount,net_amount,points,seller_id,created_at) VALUES (?,?,?,?,?,?,?,?,'PRODUCTS',100,0,100,1,?,?)",
        id(), id(), "b".repeat(64), PARTNER_A, STORE_B1, MEMBER, CARD, SCAN_A1, STAFF, at(6)));
  }

  @Test
  void theNewIndexesExist() {
    for (String index : List.of("sales_ix_partner_store", "sale_scans_ix_partner_store", "sale_scans_ix_store",
        "products_ix_category", "product_favourites_ix_product"))
      assertEquals(1, count("SELECT COUNT(*) FROM pg_indexes WHERE indexname=?", index), index);
  }
}
