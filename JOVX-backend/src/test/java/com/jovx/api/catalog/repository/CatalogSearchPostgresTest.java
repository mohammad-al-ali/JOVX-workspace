package com.jovx.api.catalog.repository;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.model.TopDiscounts;
import com.jovx.api.partners.api.PartnerTier;
import java.math.BigDecimal;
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
 * The store search SQL ({@link CatalogRepository#search}, {@link CatalogRepository#textRanks}) on the isolated local
 * PostgreSQL used by PartnerJourneyTest: a fresh database migrated from V1, dropped afterwards. Skipped without
 * JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE (CI, cloud). The partner foreign keys are dropped: products are inserted
 * directly, the store facts (minimum discount, tier) are passed to the query as the service does.
 */
@EnabledIfEnvironmentVariable(named = "JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE", matches = ".+")
class CatalogSearchPostgresTest {
  static final String DATABASE = "jovx_catalog_search_test_" + UUID.randomUUID().toString().replace("-", "");
  static final String OPTIONS = "?connectTimeout=5&socketTimeout=15&options=-c%20TimeZone=UTC";
  static final Instant NOW = Instant.now().truncatedTo(ChronoUnit.MICROS);
  static final String CATEGORY = "7f0b1c1e-0012-4a00-8000-000000000012";
  static JdbcTemplate server;
  static DriverManagerDataSource source;
  static boolean created;
  /** A regular store (minimum discount 10%, 2% points) and a gold one (20%, 8% points). */
  static final UUID REGULAR = UUID.randomUUID(), GOLD = UUID.randomUUID();
  static final List<UUID> STORES = List.of(REGULAR, GOLD);
  static final List<BigDecimal> MINIMUMS = List.of(new BigDecimal("10"), new BigDecimal("20"));
  static final List<Integer> POINTS_PERCENTS = List.of(PartnerTier.REGULAR.pointsPercent(),
      PartnerTier.GOLD.pointsPercent());
  CatalogRepository repository;
  JdbcTemplate jdbc;
  int offsetSeconds;

  @BeforeAll
  static void database() throws Exception {
    String password = Files.readString(Path.of(System.getenv("JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE"))).strip();
    server = new JdbcTemplate(new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/postgres" + OPTIONS,
        "postgres", password));
    String directory = server.queryForObject("SHOW data_directory", String.class).replace('\\', '/')
        .toLowerCase(Locale.ROOT);
    if (!directory.endsWith("/outputs/jovx/.local/postgres-native/data")) throw new IllegalStateException("Wrong PostgreSQL instance");
    if (!DATABASE.matches("jovx_catalog_search_test_[a-f0-9]{32}")) throw new IllegalStateException("Unsafe test database");
    server.execute("CREATE DATABASE " + DATABASE + " TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'");
    created = true;
    source = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:15432/" + DATABASE + OPTIONS, "postgres", password);
    Flyway.configure().dataSource(source).cleanDisabled(true).locations("classpath:db/postgresql").load().migrate();
    var jdbc = new JdbcTemplate(source);
    jdbc.execute("ALTER TABLE products DROP CONSTRAINT products_fk_store");
    jdbc.execute("ALTER TABLE products DROP CONSTRAINT products_fk_creator");
  }

  @AfterAll
  static void drop() {
    if (created && DATABASE.matches("jovx_catalog_search_test_[a-f0-9]{32}")) server.execute("DROP DATABASE " + DATABASE);
  }

  @BeforeEach
  void clean() {
    jdbc = new JdbcTemplate(source);
    repository = new CatalogRepository(source);
    jdbc.update("DELETE FROM product_favourites");
    jdbc.update("DELETE FROM products");
    offsetSeconds = 0;
  }

  /** Approved, published product; memberPrice null means the store's automatic price. Returns its id. */
  UUID product(UUID store, String name, String description, long price, Long memberPrice, long points, Integer stock) {
    var id = UUID.randomUUID();
    jdbc.update("INSERT INTO products(id,request_id,store_id,partner_id,category_id,name,description,price_amount,"
            + "member_price_amount,points,stock_tracked,stock,review_status,published,created_by,created_at,updated_at)"
            + " VALUES (?,?,?,?,?,?,?,?,?,?,?,?,'APPROVED',TRUE,?,?,?)",
        id.toString(), UUID.randomUUID().toString(), store.toString(), UUID.randomUUID().toString(), CATEGORY, name,
        description, price, memberPrice, points, stock != null, stock, UUID.randomUUID().toString(),
        Timestamp.from(NOW.plusSeconds(offsetSeconds)), Timestamp.from(NOW));
    offsetSeconds++;
    return id;
  }

  ProductSearch query(String text, ProductSort sort, int offset, int limit) {
    return new ProductSearch(text, null, null, null, null, null, null, sort, offset, limit);
  }

  SearchPage search(String text, ProductSort sort, int offset, int limit) {
    return repository.search(STORES, MINIMUMS, POINTS_PERCENTS, query(text, sort, offset, limit), List.of());
  }

  static PartnerTier tier(Product p) {
    return p.storeId().equals(GOLD) ? PartnerTier.GOLD : PartnerTier.REGULAR;
  }

  /** The points shown on the card: what the service sends, the tier's earned points. */
  static long shownPoints(SearchHit h) {
    return tier(h.product()).earnedPoints(h.product().points(), h.product().priceAmount());
  }

  /** The percent shown on the card: what the service sends, whole and rounded down. */
  static int shownPercent(SearchHit h) {
    return TopDiscounts.percent(h.product().priceAmount(), h.memberPrice());
  }

  static List<UUID> ids(SearchPage page) {
    return page.hits().stream().map(h -> h.product().id()).toList();
  }

  void pointsAndDiscountCatalog() {
    // regular store: automatic price is 10% off, 2% points of the price
    product(REGULAR, "a", null, 10_000, null, 0, 5);        // shows 200 points, 10%
    product(REGULAR, "b", null, 10_000, null, 500, 5);      // set points beat the minimum: 500, 10%
    product(REGULAR, "c", null, 10_000, 9_000L, 100, 5);    // 200 (minimum), 10%
    product(REGULAR, "d", null, 10_000, 5_000L, 0, 5);      // 200, 50%
    product(REGULAR, "e", null, 7_777, 7_777L, 0, 5);       // no discount at all, 156
    product(REGULAR, "f", null, 10_000, 0L, 0, 0);          // free for members: 100%, out of stock
    // gold store: automatic price is 20% off, 8% points
    product(GOLD, "g", null, 10_000, null, 0, 5);           // 800 points, 20%
    product(GOLD, "h", null, 10_000, null, 900, 5);         // 900, 20%
    product(GOLD, "i", null, 3_333, 2_501L, 0, 5);          // 267 points, 24.9% shows 24
    product(GOLD, "j", null, 3_333, 2_500L, 0, 5);          // 267, 24.9% (a hair more) shows 24
    product(GOLD, "k", null, 10_000, 9_999L, 0, 5);         // 800, 0.01% shows 0
  }

  @Test
  void pointsAreSortedByWhatTheMemberEarnsAsShownOnTheCardWithATieBreakById() {
    pointsAndDiscountCatalog();

    var all = search("", ProductSort.POINTS_DESC, 0, 50);

    assertEquals(10, all.total(), "the out of stock product is not counted");
    var shown = all.hits().stream().map(CatalogSearchPostgresTest::shownPoints).toList();
    assertEquals(shown.stream().sorted(Comparator.reverseOrder()).toList(), shown, "descending by the shown points");
    assertEquals(900, shown.getFirst());
    assertEquals(List.of(800L, 800L, 500L), shown.subList(1, 4), "two gold products at 800, then the set 500");
    // equal points keep one order, by id, however often it is asked
    var expected = all.hits().stream().sorted(Comparator.comparing((SearchHit h) -> -shownPoints(h))
        .thenComparing(h -> h.product().id().toString())).map(h -> h.product().id()).toList();
    assertEquals(expected, ids(all));
    assertEquals(ids(all), ids(search("", ProductSort.POINTS_DESC, 0, 50)));
  }

  @Test
  void discountIsSortedByTheExactPercentWhoseWholePartIsShownWithTies() {
    pointsAndDiscountCatalog();

    var all = search("", ProductSort.DISCOUNT_PERCENT_DESC, 0, 50);

    var percents = all.hits().stream().map(CatalogSearchPostgresTest::shownPercent).toList();
    assertEquals(percents.stream().sorted(Comparator.reverseOrder()).toList(), percents,
        "the shown percent never goes up down the list");
    assertEquals(50, percents.getFirst(), "the free but out of stock product is not shown");
    assertEquals(0, percents.getLast());
    // i and j show 24 both; the larger exact percent (j, 833/3333) comes first, then equal percents by id
    var names = all.hits().stream().map(h -> h.product().name()).toList();
    assertTrue(names.indexOf("j") < names.indexOf("i"));
    assertTrue(names.indexOf("k") < names.indexOf("e"), "k shows 0 but saves 0.01%, e saves nothing");
    assertEquals(ids(all), ids(search("", ProductSort.DISCOUNT_PERCENT_DESC, 0, 50)));
  }

  @Test
  void aSecondPageContinuesTheFirstWithoutRepeatingAnything() {
    pointsAndDiscountCatalog();
    for (var sort : List.of(ProductSort.POINTS_DESC, ProductSort.DISCOUNT_PERCENT_DESC)) {
      var whole = ids(search("", sort, 0, 50));
      var pages = new ArrayList<UUID>();
      for (int offset = 0; offset < 10; offset += 4) {
        var page = search("", sort, offset, 4);
        assertEquals(10, page.total());
        pages.addAll(ids(page));
      }
      assertEquals(whole, pages, sort + ": pages of 4 add up to the whole list");
      assertEquals(10, new HashSet<>(pages).size(), sort + ": no product twice");
    }
  }

  @Test
  void aProductOutOfStockIsInNoSortNoTotalNoPageAndNoFavouritesListAndComesBackWithItsStock() {
    pointsAndDiscountCatalog();   // "f" is tracked with stock 0
    var sold = jdbc.queryForObject("SELECT id FROM products WHERE name='f'", String.class);
    var free = UUID.fromString(sold);
    var untracked = product(REGULAR, "u", null, 10_000, 5_000L, 0, null);   // stock not tracked: always in stock

    for (var sort : List.of(ProductSort.NEWEST, ProductSort.PRICE_ASC, ProductSort.PRICE_DESC, ProductSort.SAVING_DESC,
        ProductSort.POINTS_DESC, ProductSort.NAME, ProductSort.DISCOUNT_PERCENT_DESC)) {
      var page = search("", sort, 0, 50);
      assertEquals(11, page.total(), sort.name());
      assertFalse(ids(page).contains(free), sort + ": absent");
      assertTrue(ids(page).contains(untracked), sort + ": an untracked product stays");
      assertFalse(ids(search("", sort, 5, 3)).contains(free));
    }
    var keys = repository.searchKeys(STORES, MINIMUMS, POINTS_PERCENTS, query("", ProductSort.RECOMMENDED, 0, 20), List.of());
    assertEquals(11, keys.size());
    assertTrue(keys.stream().noneMatch(k -> k.productId().equals(free)));
    assertTrue(repository.hits(STORES, MINIMUMS, List.of(free)).isEmpty(), "a page read skips it too");
    assertEquals(11, repository.categoryEntries(STORES, MINIMUMS, POINTS_PERCENTS, UUID.fromString(CATEGORY)).size());
    assertEquals(1, jdbc.queryForObject("SELECT count(*) FROM products WHERE id=? AND stock=0", Integer.class, sold),
        "the partner's own list still has it (it is a row read by storeProducts)");
    assertEquals(12, repository.storeProducts(REGULAR).size() + repository.storeProducts(GOLD).size(),
        "management lists keep every product");

    // a favourite that ran out disappears, and is still a favourite when it is back
    var account = UUID.randomUUID();
    jdbc.execute("ALTER TABLE product_favourites DROP CONSTRAINT IF EXISTS product_favourites_fk_account");
    jdbc.update("INSERT INTO product_favourites(account_id,product_id,created_at) VALUES (?,?,?)",
        account.toString(), sold, Timestamp.from(NOW));
    var mine = new ProductSearch("", null, null, null, null, null, account, ProductSort.NEWEST, 0, 50);
    assertEquals(0, repository.search(STORES, MINIMUMS, POINTS_PERCENTS, mine, List.of()).total());

    jdbc.update("UPDATE products SET stock=3 WHERE id=?", sold);
    assertEquals(12, search("", ProductSort.NEWEST, 0, 50).total(), "back in stock: back in the list");
    assertEquals(List.of(free), ids(repository.search(STORES, MINIMUMS, POINTS_PERCENTS, mine, List.of())));
    jdbc.update("UPDATE products SET stock=0 WHERE id=?", sold);
    assertEquals(11, search("", ProductSort.NEWEST, 0, 50).total());
  }

  @Test
  void aTextMatchingTheNameComesBeforeOneMatchingOnlyTheDescriptionInEverySort() {
    var descriptionOnly = product(REGULAR, "شاي أخضر", "قهوة عربية فاخرة", 10_000, 8_000L, 900, 5);
    var nameOnly = product(REGULAR, "قهوة تركية", "مشروب ساخن", 10_000, 9_500L, 10, 5);
    var both = product(GOLD, "قهوة بالحليب", "قهوة وحليب", 10_000, 9_900L, 0, 5);
    product(GOLD, "عصير", "برتقال", 10_000, 5_000L, 0, 5);

    for (var sort : List.of(ProductSort.NEWEST, ProductSort.PRICE_ASC, ProductSort.PRICE_DESC, ProductSort.SAVING_DESC,
        ProductSort.POINTS_DESC, ProductSort.NAME, ProductSort.DISCOUNT_PERCENT_DESC)) {
      var found = ids(search("قهوه", sort, 0, 50));
      assertEquals(3, found.size(), sort.name());
      assertEquals(descriptionOnly, found.getLast(), sort + ": the description-only product is last");
      assertEquals(Set.of(nameOnly, both), new HashSet<>(found.subList(0, 2)), sort.name());
      var ranks = repository.textRanks(STORES, MINIMUMS, POINTS_PERCENTS, query("قهوه", sort, 0, 50), List.of());
      assertEquals(Map.of(nameOnly, 0, both, 0, descriptionOnly, 2), ranks, "by normalized text (ه for ة)");
    }
  }

  @Test
  void insideEachGroupTheChosenSortIsKept() {
    var d1 = product(REGULAR, "x1", "كتاب", 10_000, 9_000L, 100, 5);   // description only, 200 points
    var d2 = product(REGULAR, "x2", "كتاب", 10_000, 9_000L, 600, 5);   // description only, 600 points
    var n1 = product(REGULAR, "كتاب 1", "x", 10_000, 9_000L, 300, 5);  // by name, 300
    var n2 = product(REGULAR, "كتاب 2", "x", 10_000, 9_000L, 700, 5);  // by name, 700

    assertEquals(List.of(n2, n1, d2, d1), ids(search("كتاب", ProductSort.POINTS_DESC, 0, 50)));
    assertEquals(List.of(n1, n2, d1, d2), ids(search("كتاب", ProductSort.NAME, 0, 50)));
  }

  @Test
  void pagesOfATextSearchKeepTheNameGroupFirstAndNothingRepeats() {
    var wanted = new ArrayList<UUID>();
    var byDescription = new ArrayList<UUID>();
    for (int n = 0; n < 5; n++) byDescription.add(product(REGULAR, "ب" + n, "حليب", 10_000, 9_000L, 0, 5));
    for (int n = 0; n < 5; n++) wanted.add(product(GOLD, "حليب " + n, null, 10_000, 9_000L, 0, 5));

    var pages = new ArrayList<UUID>();
    for (int offset = 0; offset < 10; offset += 3) {
      var page = search("حليب", ProductSort.NEWEST, offset, 3);
      assertEquals(10, page.total());
      pages.addAll(ids(page));
    }

    assertEquals(10, new HashSet<>(pages).size());
    assertEquals(Set.copyOf(wanted), new HashSet<>(pages.subList(0, 5)), "the five name matches fill the first five slots");
    assertEquals(Set.copyOf(byDescription), new HashSet<>(pages.subList(5, 10)));
  }

  @Test
  void aMatchThroughTheStoreNameOnlyComesAfterNameAndDescriptionMatches() {
    var byName = product(REGULAR, "متجر الحلويات", null, 10_000, 9_000L, 0, 5);
    var inGold = product(GOLD, "عصير", "برتقال", 10_000, 9_000L, 0, 5);   // newer, so first by NEWEST alone

    var byDescription = product(REGULAR, "كتاب", "من متجر قريب", 10_000, 9_000L, 0, 5);   // newest of all

    var q = query("متجر", ProductSort.NEWEST, 0, 50);
    var page = repository.search(STORES, MINIMUMS, POINTS_PERCENTS, q, List.of(GOLD));

    assertEquals(List.of(byName, byDescription, inGold), ids(page), "name, then description, then store name only");
    assertEquals(Map.of(byName, 0, byDescription, 2, inGold, 3),
        repository.textRanks(STORES, MINIMUMS, POINTS_PERCENTS, q, List.of(GOLD)));
  }

  @Test
  void aNameStartingWithTheTextComesBeforeOneContainingItBeforeDescriptionBeforeStoreName() {
    var store = product(GOLD, "عصير", "برتقال", 10_000, 9_000L, 0, 5);               // store name only (newest of its group)
    var description = product(REGULAR, "مشاوي مشكلة", "لحم فروج وغنم", 10_000, 9_000L, 0, 5);
    var inside = product(REGULAR, "كنافة نابلسية", null, 10_000, 9_000L, 0, 5);
    var dress = product(REGULAR, "فستان صيفي", null, 10_000, 9_000L, 0, 5);
    var chicken = product(REGULAR, "فروج مشوي", null, 10_000, 9_000L, 0, 5);          // newest of all

    var q = query("ف", ProductSort.NEWEST, 0, 50);
    var page = repository.search(STORES, MINIMUMS, POINTS_PERCENTS, q, List.of(GOLD));

    assertEquals(List.of(chicken, dress, inside, description, store), ids(page),
        "prefix (newest first), then contains in the name, then description, then store name only");
    assertEquals(Map.of(chicken, 0, dress, 0, inside, 1, description, 2, store, 3),
        repository.textRanks(STORES, MINIMUMS, POINTS_PERCENTS, q, List.of(GOLD)));
    assertEquals(Set.of(dress, chicken), new HashSet<>(ids(search("ف", ProductSort.NAME, 0, 50)).subList(0, 2)),
        "the prefix group stays first in every sort");
  }

  @Test
  void thePrefixIsCaseInsensitiveForLatinNamesAndAWholeNameIsAPrefixToo() {
    var upper = product(REGULAR, "Fresh Juice", null, 10_000, 9_000L, 0, 5);
    var inside = product(REGULAR, "Soft Fish", null, 10_000, 9_000L, 0, 5);
    var q = query("fre", ProductSort.NEWEST, 0, 50);
    assertEquals(Map.of(upper, 0), repository.textRanks(STORES, MINIMUMS, POINTS_PERCENTS, q, List.of()));

    var q2 = query("fish", ProductSort.NEWEST, 0, 50);
    assertEquals(Map.of(inside, 1), repository.textRanks(STORES, MINIMUMS, POINTS_PERCENTS, q2, List.of()));
    var q3 = query("soft fish", ProductSort.NEWEST, 0, 50);
    assertEquals(Map.of(inside, 0), repository.textRanks(STORES, MINIMUMS, POINTS_PERCENTS, q3, List.of()));
  }

  @Test
  void aPercentSignInTheTextIsLiteralInThePrefixToo() {
    var prefix = product(REGULAR, "50% off", null, 10_000, 9_000L, 0, 5);
    var inside = product(REGULAR, "sale 50% now", null, 10_000, 9_000L, 0, 5);
    product(REGULAR, "500 pieces", null, 10_000, 9_000L, 0, 5);   // "50%" must not act as a wildcard

    var q = query("50%", ProductSort.NEWEST, 0, 50);
    assertEquals(Map.of(prefix, 0, inside, 1), repository.textRanks(STORES, MINIMUMS, POINTS_PERCENTS, q, List.of()));
    assertEquals(List.of(prefix, inside), ids(search("50%", ProductSort.NEWEST, 0, 50)));
  }

  @Test
  void aWholeNumberOfPointsIsComputedLikeTheCardRoundingHalfUp() {
    // 12,345 at 2% is 246.9 -> 247; the sort and the card must agree on the rounding
    var rounded = product(REGULAR, "r", null, 12_345, 12_000L, 0, 5);
    var below = product(REGULAR, "s", null, 12_345, 12_000L, 246, 5);
    var above = product(REGULAR, "t", null, 12_345, 12_000L, 248, 5);

    var hits = search("", ProductSort.POINTS_DESC, 0, 50).hits();
    assertEquals(List.of(248L, 247L, 247L), hits.stream().map(CatalogSearchPostgresTest::shownPoints).toList());
    assertEquals(above, hits.getFirst().product().id());
  }
}
