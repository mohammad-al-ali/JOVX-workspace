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
    for (int n = 1; n <= numbers.last(); n++) assertTrue(numbers.contains(n), "Migration V" + n + " is missing");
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

  /**
   * The points store reads and writes only V44 tables and the two permission rows and five notification kinds it adds:
   * without them every reward route, the expiry job and account deletion fail. Fails until the owner renames
   * {@code V44__rewards_store.sql.pending} and applies it with {@code backend-migrate}.
   */
  @Test
  void theRewardsStoreMigrationV44IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V44__")).toList();
    assertEquals(1, found.size(),
        "V44__rewards_store.sql is missing from src/main/resources/db/postgresql (rename the .pending file): the"
            + " points store, the account deletion that closes its reservations and the expiry job need it, and"
            + " `backend-migrate` must apply it before this code reaches main");
    assertRewardsMigration(new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8));
  }

  /** The same content check on the file as the owner receives it, so a wrong .pending file is caught before the rename. */
  @Test
  void theRewardsStoreMigrationFileCarriesWhatTheCodeReads() throws Exception {
    var resolver = new PathMatchingResourcePatternResolver();
    var files = new ArrayList<>(List.of(resolver.getResources("classpath:db/postgresql/V44__rewards_store.sql*")));
    assertEquals(1, files.size(), "Exactly one V44__rewards_store.sql or .sql.pending file is expected");
    assertRewardsMigration(new String(files.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8));
  }

  private static void assertRewardsMigration(String sql) {
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "(49,'rewards.manage'", "(50,'rewards.handover'", "CREATE TABLE \"reward_products\"",
        "\"request_id\"", "\"image_key\"", "\"pickup_months\" smallint NOT NULL DEFAULT 3",
        "CREATE TABLE \"reward_reservations\"", "\"expires_at\"", "\"reminder_sent_at\"",
        "CREATE TABLE \"reward_pickup_scans\"", "CREATE TABLE \"reward_admin_events\"", "'REWARD_RESERVED'",
        "'REWARD_REMINDER'", "'REWARD_EXPIRED'", "'REWARD_DELIVERED'", "'REWARD_CANCELLED'"))
      assertTrue(sql.contains(needed), "V44 does not contain: " + needed);
    // Additive only: nothing existing is altered or dropped.
    String code = sql.toLowerCase(Locale.ROOT).replaceAll("--[^\n]*", "");
    assertFalse(code.contains("drop "), "V44 must not drop anything");
    assertFalse(code.contains("alter table"), "V44 must not alter an existing table");
  }

  /**
   * The points banner code reads and writes only V45 tables. V45 is applied by the owner (the file stays
   * {@code V45__points_banner.sql.pending} until then), so this checks the file as the owner receives it, whichever
   * name it has.
   */
  @Test
  void thePointsBannerMigrationFileCarriesWhatTheCodeReads() throws Exception {
    var files = new ArrayList<>(List.of(
        new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V45__points_banner.sql*")));
    assertEquals(1, files.size(), "Exactly one V45__points_banner.sql or .sql.pending file is expected");
    var sql = new String(files.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "CREATE TABLE \"points_banner\"", "\"id\" = 1", "\"title\" varchar(60)",
        "\"body\" varchar(140)", "\"image_key\"", "\"enabled\" boolean", "\"updated_by\"",
        "CREATE TABLE \"points_banner_events\"", "points_banner_chk_complete"))
      assertTrue(sql.contains(needed), "V45 does not contain: " + needed);
    String code = sql.toLowerCase(Locale.ROOT).replaceAll("--[^\n]*", "");
    assertFalse(code.contains("drop "), "V45 must not drop anything");
    assertFalse(code.contains("alter table"), "V45 must not alter an existing table");
    assertFalse(code.contains("into \"permissions\"") || code.contains("into permissions"), "V45 adds no permission");
  }

  /**
   * Every read and save of the points banner names {@code points_banner.audience}: without V47 the member points page
   * and the administration of the banner fail. V47 is delivered as a .pending file (the owner renames it and applies it
   * with {@code backend-migrate} before the code reaches main), so either name is accepted.
   */
  @Test
  void thePointsBannerAudienceMigrationV47IsPresentOrPendingAndCarriesWhatTheCodeReads() throws Exception {
    var found = List.of(new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V47__*"));
    assertEquals(1, found.size(), "Exactly one V47 file (.sql or its .pending form) is expected");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "ADD COLUMN \"audience\" varchar(16) NOT NULL DEFAULT 'ALL'",
        "\"points_banner_chk_audience\"", "'ALL','HOLDER','FAMILY'"))
      assertTrue(sql.contains(needed), "V47 does not contain: " + needed);
    String code = sql.toLowerCase(Locale.ROOT).replaceAll("--[^\n]*", "");
    for (String forbidden : List.of("drop ", "rename ", "update ", "delete ", "truncate ", "alter column"))
      assertFalse(code.contains(forbidden), "V47 must be additive: " + forbidden);
  }

  /**
   * Every scan reads {@code member_cart_items}: without V48 no sale can start. Delivered as a .pending file like V47
   * (the owner renames it and applies it before the code reaches main), so either name is accepted.
   */
  @Test
  void theMemberCartMigrationV48IsPresentOrPendingAndCarriesWhatTheCodeReads() throws Exception {
    var found = List.of(new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V48__*"));
    assertEquals(1, found.size(), "Exactly one V48 file (.sql or its .pending form) is expected");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "CREATE TABLE \"member_cart_items\"", "\"expires_at\"",
        "ALTER TABLE \"sale_lines\" ALTER COLUMN \"product_id\" DROP NOT NULL"))
      assertTrue(sql.contains(needed), "V48 does not contain: " + needed);
  }

  /**
   * The points ad place is a row of {@code ad_placements}: without V49 no campaign can be put there. Delivered as a
   * .pending file (the owner renames it, after V48, and applies it before the code reaches main).
   */
  @Test
  void thePointsAdPlaceMigrationV49IsPresentOrPendingAndCarriesWhatTheCodeReads() throws Exception {
    var found = List.of(new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V49__*"));
    assertEquals(1, found.size(), "Exactly one V49 file (.sql or its .pending form) is expected");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of("SET LOCAL lock_timeout", "'POINTS_TOP'", "ADD COLUMN \"audience\"",
        "INSERT INTO \"ad_placements\""))
      assertTrue(sql.contains(needed), "V49 does not contain: " + needed);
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
   * The store logo and links code reads {@code partner_stores.logo_key} and the V46 columns on every partner read and
   * every public stores read, and approving or refusing a logo raises the STORE_LOGO_REVIEWED notification: without
   * V46 those fail. V46 is delivered as {@code V46__store_logo_social.sql.pending} (the owner renames it and applies it
   * with {@code backend-migrate} before the code reaches main), so this guard accepts either name. Flyway ignores the
   * pending file, and so does {@link #migrationNumbersAreConsecutiveFromOne}; once it is renamed the numbers V44 and V45
   * must exist as well (they are taken by other branches), or that test fails until they are merged.
   */
  @Test
  void theStoreLogoMigrationV46IsPresentOrPendingAndCarriesWhatTheCodeReads() throws Exception {
    var found = List.of(new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V46__*"));
    assertEquals(1, found.size(), "Exactly one V46 file (V46__store_logo_social.sql or its .pending form) is expected");
    String name = Objects.requireNonNull(found.getFirst().getFilename());
    assertTrue(name.equals("V46__store_logo_social.sql") || name.equals("V46__store_logo_social.sql.pending"), name);
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "ADD COLUMN \"instagram_url\" varchar(300)", "ADD COLUMN \"facebook_url\" varchar(300)",
        "ADD COLUMN \"website_url\" varchar(300)", "ADD COLUMN \"pending_logo_key\" varchar(300)",
        "ADD COLUMN \"logo_review_status\" varchar(16) NOT NULL DEFAULT 'NONE'", "ADD COLUMN \"logo_review_reason\"",
        "ADD COLUMN \"logo_submitted_at\"", "ADD COLUMN \"logo_reviewed_at\"",
        "'NONE','PENDING','APPROVED','REJECTED'", "\"partner_stores_chk_logo_pending\"", "\"partner_stores_chk_logo_reason\"",
        "\"partner_stores_ix_logo_pending\"", "('STORE_LOGO_REVIEWED','PARTNER')"))
      assertTrue(sql.contains(needed), "V46 does not contain: " + needed);
    // Additive only: nothing is dropped, renamed, rewritten or copied, and the approved logo column is not touched.
    String code = sql.toLowerCase(Locale.ROOT).replaceAll("--[^\n]*", "");
    for (String forbidden : List.of("drop ", "rename ", "update ", "delete ", "truncate ", "alter column", "\"logo_key\""))
      assertFalse(code.contains(forbidden), "V46 must be additive: " + forbidden);
  }
}
