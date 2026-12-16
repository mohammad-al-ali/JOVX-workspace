package com.jovx.api;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.Resource;
import org.springframework.core.io.support.PathMatchingResourcePatternResolver;

/**
 * Needs no database. The PostgreSQL-gated tests are skipped in CI and in sessions without PostgreSQL, so a green run
 * says nothing about migrations; this guard at least fails when the file the code depends on is missing.
 *
 * <p>The partner tier code reads {@code partner_owners.tier*} and {@code sales.partner_tier}: without V31 applied
 * nearly every partner read and every sale fails (docs/deploy.md: the migration goes first, applied by the owner).
 */
class MigrationGuardTest {
  private static final Pattern NAME = Pattern.compile("V(\\d+)__.+\\.sql");

  private static List<Resource> migrations() throws Exception {
    return List.of(new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V*.sql"));
  }

  @Test
  void migrationNumbersAreConsecutiveFromOne() throws Exception {
    var numbers = new TreeSet<Integer>();
    for (var resource : migrations()) {
      var match = NAME.matcher(Objects.requireNonNull(resource.getFilename()));
      assertTrue(match.matches(), "Not a Vn__name.sql migration: " + resource.getFilename());
      assertTrue(numbers.add(Integer.parseInt(match.group(1))), "Two migrations share a number: " + resource.getFilename());
    }
    // V41 (partner_contact_phone) is applied to the live test DB from another branch and is not here yet; remove this
    // allowance when that branch lands.
    for (int n = 1; n <= numbers.last(); n++)
      assertTrue(numbers.contains(n) || n == 41, "Migration V" + n + " is missing");
  }

  @Test
  void theTierMigrationV31IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V31__")).toList();
    assertEquals(1, found.size(),
        "V31__partner_tiers.sql is missing from src/main/resources/db/postgresql: the partner tier code needs it,"
            + " and `backend-migrate` must apply it before this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "'partner.tier.manage'", "\"partner_owners\" ADD COLUMN \"tier\"", "\"tier_until\"", "\"tier_since\"",
        "CREATE TABLE \"partner_tier_changes\"", "\"old_tier\"", "\"sales\" ADD COLUMN \"partner_tier\""))
      assertTrue(sql.contains(needed), "V31 does not contain: " + needed);
  }

  /**
   * The store categories code reads {@code categories.sort_order}, {@code hidden}, {@code icon_key} and
   * {@code request_id} and writes {@code category_admin_events}: without V35 the public categories list, every
   * category administration route and the older reference-data category route fail.
   */
  @Test
  void theStoreCategoriesMigrationV35IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V35__")).toList();
    assertEquals(1, found.size(),
        "V35__store_categories.sql is missing from src/main/resources/db/postgresql (rename the .pending file): the"
            + " store categories code needs it, and `backend-migrate` must apply it before this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "CREATE SEQUENCE \"categories_sort_seq\"", "ADD COLUMN \"sort_order\"",
        "ADD COLUMN \"hidden\"", "ADD COLUMN \"icon_key\"", "ADD COLUMN \"request_id\"",
        "SET DEFAULT (nextval('categories_sort_seq') * 10)", "\"categories_uq_request\"",
        "CREATE TABLE \"category_admin_events\"", "'CATEGORIES_REORDERED'", "'CATEGORY_DELETED'"))
      assertTrue(sql.contains(needed), "V35 does not contain: " + needed);
  }

  /**
   * The member Store list reads {@code product_favourites} for every item it shows, and account deletion and family
   * account removal delete from it: without V36 those three fail.
   */
  @Test
  void theProductFavouritesMigrationV36IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V36__")).toList();
    assertEquals(1, found.size(),
        "V36__product_favourites.sql is missing from src/main/resources/db/postgresql: the member Store list,"
            + " account deletion and family account removal need it, and `backend-migrate` must apply it before"
            + " this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "CREATE TABLE \"product_favourites\"", "\"account_id\"", "\"product_id\"",
        "\"created_at\"", "PRIMARY KEY (\"account_id\",\"product_id\")"))
      assertTrue(sql.contains(needed), "V36 does not contain: " + needed);
  }

  /**
   * The member stores list reads {@code partner_favourites} for every page, and account deletion and family account
   * removal delete from it: without V40 those three fail.
   */
  @Test
  void thePartnerFavouritesMigrationV40IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V40__")).toList();
    assertEquals(1, found.size(),
        "V40__partner_favourites.sql is missing from src/main/resources/db/postgresql: the member stores list,"
            + " account deletion and family account removal need it, and `backend-migrate` must apply it before"
            + " this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "CREATE TABLE \"partner_favourites\"", "\"account_id\"", "\"partner_id\"",
        "\"created_at\"", "PRIMARY KEY (\"account_id\",\"partner_id\")", "REFERENCES \"partner_owners\" (\"id\")",
        "CREATE INDEX \"partner_favourites_ix_partner\""))
      assertTrue(sql.contains(needed), "V40 does not contain: " + needed);
  }

  /**
   * The partner contact phone (the WhatsApp number, owner decision 2026-12-16) is read from
   * {@code partner_owners.contact_phone} by every public stores read, the Home featured partners and the partner
   * reads: without V41 all of them fail.
   */
  @Test
  void thePartnerContactPhoneMigrationV41IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V41__")).toList();
    assertEquals(1, found.size(),
        "V41__partner_contact_phone.sql is missing from src/main/resources/db/postgresql: the public stores list,"
            + " the partner reads and the partner and administration contact phone routes need it, and"
            + " `backend-migrate` must apply it before this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "\"partner_owners\" ADD COLUMN \"contact_phone\" varchar(16) DEFAULT NULL",
        "\"partner_owners_chk_contact_phone\"", "^\\+[1-9][0-9]{1,14}$"))
      assertTrue(sql.contains(needed), "V41 does not contain: " + needed);
    // Existing partners start without a number: nothing is copied from the stores.
    assertFalse(sql.toLowerCase(Locale.ROOT).replaceAll("--[^\n]*", "").contains("update "), "V41 must copy no data");
    assertFalse(sql.toLowerCase(Locale.ROOT).replaceAll("--[^\n]*", "").contains("insert "), "V41 must copy no data");
  }

  /** The ads module reads and writes only V34 tables: without them every ad route fails. */
  @Test
  void theAdsMigrationV34IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V34__")).toList();
    assertEquals(1, found.size(),
        "V34__ads.sql is missing from src/main/resources/db/postgresql: the ads module needs it,"
            + " and `backend-migrate` must apply it before this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "(47,'ads.manage'", "CREATE TABLE \"ad_placements\"", "'HOME_TOP'", "'PARTNERS_LIST'",
        "'STORE_TOP'", "CREATE TABLE \"ad_campaigns\"", "\"request_id\"", "\"image_key\"",
        "CREATE TABLE \"ad_campaign_placements\"", "CREATE TABLE \"ad_daily_counts\"",
        "CREATE TABLE \"ad_event_receipts\"", "CREATE TABLE \"ad_admin_events\""))
      assertTrue(sql.contains(needed), "V34 does not contain: " + needed);
  }

  /**
   * The partner ratings code reads and writes {@code partner_ratings}, {@code partner_rating_reasons} and
   * {@code partner_rating_moderations}; account deletion and family account removal delete from them, and the stores
   * list reads them. Without V33 those fail.
   */
  @Test
  void theRatingsMigrationV33IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V33__")).toList();
    assertEquals(1, found.size(),
        "V33__partner_ratings.sql is missing from src/main/resources/db/postgresql (rename the .pending file): the"
            + " partner ratings code needs it, and `backend-migrate` must apply it before this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "'partner.rating.manage'", "('PARTNER_RATED','PARTNER')", "CREATE TABLE \"partner_rating_reasons\"",
        "CREATE TABLE \"partner_ratings\"", "CREATE TABLE \"partner_rating_moderations\"",
        "UNIQUE (\"partner_id\",\"account_id\")", "\"hidden_reason\"", "SET LOCAL lock_timeout"))
      assertTrue(sql.contains(needed), "V33 does not contain: " + needed);
  }

  /**
   * The server refuses a second store with {@code PARTNER_STORE_EXISTS} and relies on V43's {@code UNIQUE (partner_id)}
   * as the last line of defence; V43 is NOT additive (it deletes the extra test stores), so it must be applied with
   * `backend-migrate` before this code reaches main.
   */
  @Test
  void theSingleStoreMigrationV43IsPresentAndCarriesTheRules() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V43__")).toList();
    assertEquals(1, found.size(),
        "V43__partner_single_store.sql is missing from src/main/resources/db/postgresql: one store per partner needs it,"
            + " and `backend-migrate` must apply it before this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "ORDER BY k.\"created_at\", k.\"id\"", "UNIQUE (\"partner_id\")",
        "ALTER TABLE \"sales\" ADD CONSTRAINT \"sales_fk_store\"", "ALTER TABLE \"sale_scans\" ADD CONSTRAINT \"sale_scans_fk_store\"",
        "REFERENCES \"partner_stores\" (\"partner_id\",\"id\")", "\"products_ix_category\"",
        "\"product_favourites_ix_product\"", "\"sale_scans_ix_store\""))
      assertTrue(sql.contains(needed), "V43 does not contain: " + needed);
  }
}
