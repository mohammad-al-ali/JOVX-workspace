package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.model.RecommendedProducts.Item;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.partners.api.PartnerLookup.RankedPartner;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.service.PartnerLookupService;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.security.interfaces.RSAPrivateKey;
import java.time.Duration;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * sort=RANDOM of the Store's product list over real HTTP (owner decisions 2026-12-15): security filter chain, parameter
 * binding, the real services and error mapping, on the public route and on the member route. Without a database: the
 * catalog repository, the partner lookup and the session checks are stand-ins, so the SQL is covered only by
 * PartnerJourneyTest (needs PostgreSQL).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class StoreRandomOrderHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final JsonMapper JSON = JsonMapper.builder().build();
  static final UUID CITY = UUID.fromString("11111111-1111-4111-8111-111111111111");
  static final UUID CATEGORY = UUID.fromString("7f0b1c1e-0001-4a00-8000-000000000001");
  static final Instant CREATED = Instant.parse("2026-11-01T00:00:00Z");
  static final String PUBLIC = "/api/v1/public/products", MEMBER = "/api/v1/member/products";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean CatalogRepository repository;
  @MockitoBean PartnerLookupService partners;
  @TestBean(name = "catalogTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID holder = UUID.randomUUID();
  final UUID goldPartner = UUID.randomUUID(), regularPartner = UUID.randomUUID();
  final ListedStore goldStore = new ListedStore(UUID.randomUUID(), goldPartner, "متجر ذهبي", CITY, "دمشق",
      new BigDecimal("10"), PartnerTier.GOLD);
  final ListedStore regularStore = new ListedStore(UUID.randomUUID(), regularPartner, "متجر عادي", CITY, "دمشق",
      new BigDecimal("10"), PartnerTier.REGULAR);
  final Map<UUID, Product> products = new LinkedHashMap<>();
  final List<Item> keys = new ArrayList<>();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/store_random_http_only", "unused", "unused");
    }
  }

  static KeyPair keys() {
    try {
      var generator = KeyPairGenerator.getInstance("RSA");
      generator.initialize(2048);
      return generator.generateKeyPair();
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException(e);
    }
  }

  static Path pem(String label, byte[] der) throws Exception {
    Path file = Files.createTempFile("jovx-store-random-", ".pem");
    String body = Base64.getMimeEncoder(64, new byte[] {'\n'}).encodeToString(der);
    Files.writeString(file, "-----BEGIN " + label + "-----\n" + body + "\n-----END " + label + "-----\n");
    file.toFile().deleteOnExit();
    return file;
  }

  @DynamicPropertySource
  static void properties(DynamicPropertyRegistry r) throws Exception {
    Path publicKey = pem("PUBLIC KEY", KEYS.getPublic().getEncoded());
    Path privateKey = pem("PRIVATE KEY", KEYS.getPrivate().getEncoded());
    r.add("jovx.security.jwt.public-key", () -> publicKey.toUri().toString());
    r.add("jovx.security.jwt.private-key", () -> privateKey.toUri().toString());
    r.add("jovx.security.jwt.issuer", () -> ISSUER);
    r.add("jovx.security.jwt.audience", () -> "jovx-api");
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/store_random_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  /** Product {@code n} of a partner: 1..10 belong to the gold partner, 11..40 to the regular one. */
  void product(int n) {
    var store = n <= 10 ? goldStore : regularStore;
    var id = new UUID(9, n);
    products.put(id, new Product(id, UUID.randomUUID(), store.id(), store.partnerId(), CATEGORY, "منتج " + n, null, 10_000,
        "SYP", null, 600, false, null, ReviewStatus.APPROVED, null, true, 1, CREATED.plusSeconds(n), CREATED));
    keys.add(new Item(id, store.partnerId(), CATEGORY, CREATED.plusSeconds(n)));
  }

  @BeforeEach
  void aGoldStoreAndARegularStoreWithFortyProducts() {
    reset(repository, partners, sessions);
    products.clear();
    keys.clear();
    for (int n = 1; n <= 40; n++) product(n);
    when(partners.listedStores()).thenReturn(List.of(goldStore, regularStore));
    when(partners.dailyOrder(any())).thenReturn(List.of(new RankedPartner(goldPartner, PartnerTier.GOLD, true),
        new RankedPartner(regularPartner, PartnerTier.REGULAR, false)));
    when(repository.categories(false)).thenReturn(List.of(new Category(CATEGORY, "وجبات", 1, true)));
    when(repository.images(anyCollection())).thenReturn(Map.of());
    when(repository.searchKeys(anyList(), anyList(), anyList(), any(), anyCollection())).thenReturn(List.copyOf(keys));
    when(repository.hits(anyList(), anyList(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> wanted = call.getArgument(2);
      var found = new ArrayList<SearchHit>();
      for (var id : wanted) found.add(new SearchHit(products.get(id), 9_000));
      Collections.reverse(found); // the database answers in its own order
      return found;
    });
  }

  String token(UUID subject, String role) throws Exception {
    when(sessions.authorities(any())).thenReturn(List.of("ROLE_" + role));
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(subject.toString())
        .claim("sid", UUID.randomUUID().toString()).claim("token_use", "access").claim("role", role)
        .jwtID(UUID.randomUUID().toString()).issueTime(Date.from(now)).notBeforeTime(Date.from(now))
        .expirationTime(Date.from(now.plusSeconds(300))).build();
    var jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claims);
    jwt.sign(new RSASSASigner((RSAPrivateKey) KEYS.getPrivate()));
    return jwt.serialize();
  }

  HttpResponse<String> get(String path, String token) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).timeout(Duration.ofSeconds(20));
    if (token != null) request.header("Authorization", "Bearer " + token);
    return client.send(request.GET().build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static JsonNode page(HttpResponse<String> response) {
    assertEquals(200, response.statusCode(), response.body());
    return JSON.readTree(response.body());
  }

  static List<Integer> numbers(JsonNode page) {
    var out = new ArrayList<Integer>();
    for (var item : page.path("items")) out.add((int) UUID.fromString(item.path("id").asString()).getLeastSignificantBits());
    return out;
  }

  static void assertInvalidQuery(HttpResponse<String> response) {
    assertEquals(400, response.statusCode(), response.body());
    assertEquals("{\"code\":\"INVALID_QUERY\",\"status\":400}", response.body());
  }

  @Test
  void aGuestGetsTheFeaturedPartnersFirstThenTheSeededRestAndNothingTwice() throws Exception {
    var all = page(get(PUBLIC + "?sort=RANDOM&seed=2026&limit=50", null));

    assertEquals(40, all.path("total").asLong());
    var order = numbers(all);
    assertEquals(40, new HashSet<>(order).size(), "no product twice");
    assertTrue(order.subList(0, 4).stream().allMatch(n -> n <= 10), "four products of the gold partner first");
    assertTrue(order.subList(4, 8).stream().allMatch(n -> n > 10), "then four of the regular partner");
    assertEquals(9_000, all.path("items").get(0).path("memberPriceAmount").asLong());
    assertTrue(all.path("items").get(0).path("favourite").isMissingNode() || all.path("items").get(0).path("favourite").isNull(),
        "the public route does not tell favourites");
    verify(repository, never()).search(any(), any(), any(), any(), any());
  }

  @Test
  void theSameSeedPagesThroughOneListAndAnotherSeedShufflesTheRest() throws Exception {
    var whole = numbers(page(get(PUBLIC + "?sort=RANDOM&seed=2026&limit=50", null)));
    var paged = new ArrayList<Integer>();
    for (int from = 0; from < 40; from += 15) {
      var one = page(get(PUBLIC + "?sort=RANDOM&seed=2026&limit=15&offset=" + from, null));
      assertEquals(40, one.path("total").asLong());
      assertEquals(from, one.path("offset").asInt());
      paged.addAll(numbers(one));
    }
    assertEquals(whole, paged, "page 2 continues page 1");
    assertEquals(whole, numbers(page(get(PUBLIC + "?sort=RANDOM&seed=2026&limit=50", null))), "and again");

    var other = numbers(page(get(PUBLIC + "?sort=RANDOM&seed=2027&limit=50", null)));
    assertNotEquals(whole, other);
    for (var list : List.of(whole, other)) {
      assertTrue(list.subList(0, 4).stream().allMatch(n -> n <= 10), "four gold products first with any seed");
      assertTrue(list.subList(4, 8).stream().allMatch(n -> n > 10), "then four regular ones");
    }
    assertNotEquals(whole.subList(0, 8), other.subList(0, 8), "the front follows the seed");
    assertEquals(0, page(get(PUBLIC + "?sort=RANDOM&seed=2026&offset=40", null)).path("items").size(), "past the end");
  }

  @Test
  void theOtherFiltersReachTheQueryBeforeTheOrderRuns() throws Exception {
    page(get(PUBLIC + "?sort=RANDOM&seed=1&categoryId=" + CATEGORY + "&inStock=true&minPrice=100&q=%D9%88%D8%AC%D8%A8%D8%A9", null));

    var asked = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository).searchKeys(anyList(), anyList(), anyList(), asked.capture(), anyCollection());
    assertEquals(ProductSort.RANDOM, asked.getValue().sort());
    assertEquals(CATEGORY, asked.getValue().categoryId());
    assertEquals(100L, asked.getValue().minPrice());
    assertEquals("وجبه", asked.getValue().text());
  }

  @Test
  void randomNeedsASeedAndEverySeedMustBeAnIntegerFromZeroToTwoToTheThirtyFirstMinusOne() throws Exception {
    assertInvalidQuery(get(PUBLIC + "?sort=RANDOM", null));
    assertInvalidQuery(get(PUBLIC + "?sort=RANDOM&seed=", null));
    for (String seed : List.of("abc", "-1", "%2B5", "1.5", "2147483648", "12345678901", "0x10", "1e3"))
      assertInvalidQuery(get(PUBLIC + "?sort=RANDOM&seed=" + seed, null));
    for (String seed : List.of("0", "1", "2147483647", "0000000007"))
      assertEquals(200, get(PUBLIC + "?sort=RANDOM&seed=" + seed, null).statusCode(), "seed " + seed);
    // As in the stores list: another sort ignores the seed but still checks it.
    assertInvalidQuery(get(PUBLIC + "?sort=NEWEST&seed=abc", null));
    assertInvalidQuery(get(PUBLIC + "?seed=2147483648", null));
    assertInvalidQuery(get(PUBLIC + "?sort=RECOMMENDED&seed=-1", null));
    assertInvalidQuery(get(PUBLIC + "?sort=random&seed=1", null));
    assertInvalidQuery(get(PUBLIC + "?sort=RANDOM&seed=1&limit=51", null));
    when(repository.search(any(), any(), any(), any(), any())).thenReturn(new SearchPage(0, List.of()));
    assertEquals(200, get(PUBLIC + "?sort=NEWEST&seed=5", null).statusCode());
    assertEquals(200, get(PUBLIC + "?seed=5", null).statusCode());
  }

  @Test
  void recommendedAndTheOtherOrdersAreUntouched() throws Exception {
    var recommended = numbers(page(get(PUBLIC + "?sort=RECOMMENDED&limit=50", null)));
    assertEquals(40, recommended.size());
    assertEquals(40, new HashSet<>(recommended).size());
    assertEquals(recommended, numbers(page(get(PUBLIC + "?sort=RECOMMENDED&seed=77&limit=50", null))),
        "RECOMMENDED does not look at the seed");
  }

  @Test
  void theMemberRouteOrdersTheSameWayAndTellsTheFavourites() throws Exception {
    when(repository.favourites(any(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> shown = call.getArgument(1);
      var marked = new HashSet<UUID>();
      for (var id : shown) if (id.getLeastSignificantBits() % 2 == 0) marked.add(id);
      return marked;
    });
    var guest = numbers(page(get(PUBLIC + "?sort=RANDOM&seed=5&limit=50", null)));

    var member = page(get(MEMBER + "?sort=RANDOM&seed=5&limit=50", token(holder, "MEMBER")));

    assertEquals(guest, numbers(member), "the same list as the public route");
    for (var item : member.path("items"))
      assertEquals(UUID.fromString(item.path("id").asString()).getLeastSignificantBits() % 2 == 0,
          item.path("favourite").asBoolean(), item.toString());
    verify(sessions).requireRole(eq(holder), any(), eq("MEMBER"));

    var family = page(get(MEMBER + "?sort=RANDOM&seed=5&limit=3&offset=3", token(holder, "FAMILY_MEMBER")));
    assertEquals(guest.subList(3, 6), numbers(family), "a family account pages the same list");
  }

  @Test
  void favouritesOnlyNarrowsTheRandomListOfTheMemberRoute() throws Exception {
    page(get(MEMBER + "?sort=RANDOM&seed=5&favouritesOnly=true", token(holder, "MEMBER")));

    var asked = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository).searchKeys(anyList(), anyList(), anyList(), asked.capture(), anyCollection());
    assertEquals(holder, asked.getValue().favouritesOf());
    assertEquals(ProductSort.RANDOM, asked.getValue().sort());
  }

  @Test
  void theMemberRouteChecksTheSeedAndTheRole() throws Exception {
    String member = token(holder, "MEMBER");
    assertInvalidQuery(get(MEMBER + "?sort=RANDOM", member));
    assertInvalidQuery(get(MEMBER + "?sort=RANDOM&seed=2147483648", member));
    assertInvalidQuery(get(MEMBER + "?sort=NAME&seed=abc", member));
    assertEquals(401, get(MEMBER + "?sort=RANDOM&seed=1", null).statusCode());
    for (String role : List.of("PARTNER", "ADMIN", "PARTNER_EMPLOYEE"))
      assertEquals(403, get(MEMBER + "?sort=RANDOM&seed=1", token(UUID.randomUUID(), role)).statusCode(), role);
  }
}
