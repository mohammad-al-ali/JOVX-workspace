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

  /** The ads module reads and writes only V33 tables: without them every ad route fails. */
  @Test
  void theAdsMigrationV33IsPresentAndCarriesWhatTheCodeReads() throws Exception {
    var found = migrations().stream().filter(r -> Objects.requireNonNull(r.getFilename()).startsWith("V33__")).toList();
    assertEquals(1, found.size(),
        "V33__ads.sql is missing from src/main/resources/db/postgresql: the ads module needs it,"
            + " and `backend-migrate` must apply it before this code reaches main");
    var sql = new String(found.getFirst().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
    for (String needed : List.of(
        "SET LOCAL lock_timeout", "(46,'ads.manage'", "CREATE TABLE \"ad_placements\"", "'HOME_TOP'", "'PARTNERS_LIST'",
        "'STORE_TOP'", "CREATE TABLE \"ad_campaigns\"", "\"request_id\"", "\"image_key\"",
        "CREATE TABLE \"ad_campaign_placements\"", "CREATE TABLE \"ad_daily_counts\"",
        "CREATE TABLE \"ad_event_receipts\"", "CREATE TABLE \"ad_admin_events\""))
      assertTrue(sql.contains(needed), "V33 does not contain: " + needed);
  }
}
