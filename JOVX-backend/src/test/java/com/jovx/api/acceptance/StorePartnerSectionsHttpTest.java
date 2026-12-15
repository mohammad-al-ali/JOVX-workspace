package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.model.ProductsByPartner.Entry;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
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
 * A Store category's products in sections, one per partner, over real HTTP (owner decisions 2026-12-15): security
 * filter chain, parameter binding, the real services and error mapping, on the public route and on the member route. Without a database: the
 * catalog repository, the partner lookup and the session checks are stand-ins, so the SQL is covered only by
 * PartnerJourneyTest (needs PostgreSQL).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class StorePartnerSectionsHttpTest {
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
  final List<Entry> entries = new ArrayList<>();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/store_sections_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-store-sections-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/store_sections_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  static final String PUBLIC_SECTIONS = "/api/v1/public/products/by-partner", MEMBER_SECTIONS = "/api/v1/member/products/by-partner";

  /** Product {@code n}: 1..9 belong to the gold partner (the third is out of stock), 11..12 to the regular one. */
  void product(int n) {
    var store = n <= 10 ? goldStore : regularStore;
    boolean soldOut = n == 3;
    var id = new UUID(9, n);
    products.put(id, new Product(id, UUID.randomUUID(), store.id(), store.partnerId(), CATEGORY, "منتج " + n, null, 10_000,
        "SYP", null, 600, soldOut, soldOut ? 0 : null, ReviewStatus.APPROVED, null, true, 1, CREATED.plusSeconds(100 - n), CREATED));
    entries.add(new Entry(id, store.partnerId(), store.id(), CREATED.plusSeconds(100 - n), soldOut));
  }

  @BeforeEach
  void aGoldStoreAndARegularStore() {
    reset(repository, partners, sessions);
    products.clear();
    entries.clear();
    for (int n : new int[] {1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12}) product(n);
    when(partners.listedStores()).thenReturn(List.of(goldStore, regularStore));
    when(partners.dailyOrder(any())).thenReturn(List.of(new RankedPartner(goldPartner, PartnerTier.GOLD, true),
        new RankedPartner(regularPartner, PartnerTier.REGULAR, false)));
    when(partners.byIds(anyCollection())).thenReturn(Map.of(
        goldPartner, new PartnerRef(goldPartner, "ACTIVE", "متجر ذهبي", BigDecimal.TEN, PartnerTier.GOLD, null),
        regularPartner, new PartnerRef(regularPartner, "ACTIVE", "متجر عادي", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(repository.categories(false)).thenReturn(List.of(new Category(CATEGORY, "وجبات", 1, true)));
    when(repository.images(anyCollection())).thenReturn(Map.of());
    when(repository.categoryEntries(anyList(), anyList(), anyList(), eq(CATEGORY))).thenReturn(List.copyOf(entries));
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

  static void assertInvalidQuery(HttpResponse<String> response) {
    assertEquals(400, response.statusCode(), response.body());
    assertEquals("{\"code\":\"INVALID_QUERY\",\"status\":400}", response.body());
  }

  static List<Integer> numbers(JsonNode section) {
    var out = new ArrayList<Integer>();
    for (var item : section.path("products")) out.add((int) UUID.fromString(item.path("id").asString()).getLeastSignificantBits());
    return out;
  }

  @Test
  void aGuestGetsTheSectionsGoldFirstWithEveryFieldOfTheSection() throws Exception {
    var page = page(get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY, null));

    assertEquals(2, page.path("total").asLong());
    assertEquals(0, page.path("offset").asInt());
    assertEquals(10, page.path("limit").asInt());
    assertTrue(page.path("nextOffset").isNull() || page.path("nextOffset").isMissingNode(), "the only page");
    var gold = page.path("sections").get(0);
    assertEquals(goldPartner.toString(), gold.path("partnerId").asString());
    assertEquals("متجر ذهبي", gold.path("partnerName").asString());
    assertEquals("GOLD", gold.path("tier").asString());
    assertEquals(List.of(goldStore.id().toString()), List.of(gold.path("storeIds").get(0).asString()));
    assertEquals(1, gold.path("storeIds").size());
    assertEquals(9, gold.path("productCount").asInt(), "all of the partner's products of the category");
    assertEquals(6, gold.path("products").size(), "at most six");
    assertTrue(numbers(gold).stream().allMatch(n -> n != 3), "the sold out one is not among the six while eight are in stock");
    assertEquals(9_000, gold.path("products").get(0).path("memberPriceAmount").asLong(), "the items of the product list");
    assertEquals("وجبات", gold.path("products").get(0).path("categoryName").asString());
    var regular = page.path("sections").get(1);
    assertEquals("REGULAR", regular.path("tier").asString());
    assertEquals(List.of(11, 12), numbers(regular));
    assertEquals(2, regular.path("productCount").asInt());
    verify(repository, never()).search(any(), any(), any(), any(), any());
    verify(repository, never()).favourites(any(), anyCollection());
  }

  @Test
  void sectionsPageByOffsetAndLimitCountedInSections() throws Exception {
    var first = page(get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&limit=1", null));
    assertEquals(2, first.path("total").asLong());
    assertEquals(1, first.path("sections").size());
    assertEquals(1, first.path("nextOffset").asInt());
    var second = page(get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&limit=1&offset=1", null));
    assertEquals(1, second.path("offset").asInt());
    assertEquals("REGULAR", second.path("sections").get(0).path("tier").asString());
    assertTrue(second.path("nextOffset").isNull() || second.path("nextOffset").isMissingNode());
    assertEquals(0, page(get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&offset=2", null)).path("sections").size());
  }

  @Test
  void theCityAndAnUnknownCategoryAreHandledLikeTheProductList() throws Exception {
    page(get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&cityId=" + CITY, null));
    verify(partners).dailyOrder(CITY);

    var unknown = UUID.randomUUID();
    when(repository.categoryEntries(anyList(), anyList(), anyList(), eq(unknown))).thenReturn(List.of());
    var none = page(get(PUBLIC_SECTIONS + "?categoryId=" + unknown, null));
    assertEquals(0, none.path("total").asLong());
    assertEquals(0, none.path("sections").size());
  }

  @Test
  void theQueryIsChecked() throws Exception {
    assertEquals(400, get(PUBLIC_SECTIONS, null).statusCode(), "categoryId is required");
    assertEquals(400, get(PUBLIC_SECTIONS + "?categoryId=meals", null).statusCode());
    assertEquals(400, get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&cityId=damascus", null).statusCode());
    for (String bad : List.of("limit=0", "limit=21", "limit=-1", "offset=-1", "offset=10001"))
      assertInvalidQuery(get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&" + bad, null));
    assertEquals(400, get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&limit=many", null).statusCode());
    assertEquals(200, get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY + "&limit=20&offset=10000", null).statusCode());
  }

  @Test
  void theMemberRouteGivesTheSameSectionsWithTheFavouritesAndChecksTheRole() throws Exception {
    when(repository.favourites(any(), anyCollection())).thenAnswer(call -> {
      Collection<UUID> shown = call.getArgument(1);
      var marked = new HashSet<UUID>();
      for (var id : shown) if (id.getLeastSignificantBits() % 2 == 0) marked.add(id);
      return marked;
    });
    var guest = page(get(PUBLIC_SECTIONS + "?categoryId=" + CATEGORY, null));

    var member = page(get(MEMBER_SECTIONS + "?categoryId=" + CATEGORY, token(holder, "MEMBER")));

    for (int i = 0; i < 2; i++) {
      assertEquals(numbers(guest.path("sections").get(i)), numbers(member.path("sections").get(i)), "the same products");
      for (var item : member.path("sections").get(i).path("products"))
        assertEquals(UUID.fromString(item.path("id").asString()).getLeastSignificantBits() % 2 == 0,
            item.path("favourite").asBoolean(), item.toString());
    }
    assertEquals(200, get(MEMBER_SECTIONS + "?categoryId=" + CATEGORY, token(holder, "FAMILY_MEMBER")).statusCode());
    assertEquals(401, get(MEMBER_SECTIONS + "?categoryId=" + CATEGORY, null).statusCode());
    for (String role : List.of("PARTNER", "ADMIN", "PARTNER_EMPLOYEE"))
      assertEquals(403, get(MEMBER_SECTIONS + "?categoryId=" + CATEGORY, token(UUID.randomUUID(), role)).statusCode(), role);
    assertInvalidQuery(get(MEMBER_SECTIONS + "?categoryId=" + CATEGORY + "&limit=21", token(holder, "MEMBER")));
  }

  @Test
  void onlyReadingTheSectionsIsPublicAndTheProductListIsUntouched() throws Exception {
    for (String method : List.of("POST", "PUT", "DELETE")) {
      var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + PUBLIC_SECTIONS + "?categoryId=" + CATEGORY))
          .method(method, HttpRequest.BodyPublishers.noBody()).build();
      assertEquals(401, client.send(request, HttpResponse.BodyHandlers.ofString()).statusCode(), method);
    }
    when(repository.search(any(), any(), any(), any(), any())).thenReturn(new SearchPage(0, List.of()));
    assertEquals(200, get("/api/v1/public/products", null).statusCode(), "the list route is not shadowed by by-partner");
  }
}
