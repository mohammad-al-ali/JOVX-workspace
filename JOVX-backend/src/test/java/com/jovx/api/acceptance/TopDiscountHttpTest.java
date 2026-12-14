package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.model.CatalogModels.*;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.cache.InMemorySharedCache;
import com.jovx.api.common.cache.SharedCache;
import com.jovx.api.partners.api.PartnerListingChanged;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.service.PartnerLookupService;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.time.Duration;
import java.time.Instant;
import java.util.*;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

/**
 * The Home "Biggest discounts" route and the discount-percent order of the public search over real HTTP:
 * security filter chain, parameter binding, the real services and error mapping. Without a database:
 * the catalog repository and the partner lookup are stand-ins, so the SQL itself is covered only by
 * PartnerJourneyTest (needs PostgreSQL).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class TopDiscountHttpTest {
  static final String TOP = "/api/v1/public/home/top-discounts";
  static final UUID CITY = UUID.fromString("11111111-1111-4111-8111-111111111111");
  static final UUID OTHER_CITY = UUID.fromString("22222222-2222-4222-8222-222222222222");
  static final UUID SWEETS = UUID.fromString("7f0b1c1e-0001-4a00-8000-000000000001");
  static final UUID DRINKS = UUID.fromString("7f0b1c1e-0002-4a00-8000-000000000002");
  static final Instant CREATED = Instant.parse("2026-11-01T00:00:00Z");
  @LocalServerPort int port;
  @Autowired ApplicationEventPublisher events;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean CatalogRepository repository;
  @MockitoBean PartnerLookupService partners;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final ListedStore near = new ListedStore(UUID.randomUUID(), UUID.randomUUID(), "حلويات الشام", CITY, "دمشق", new BigDecimal("10"), PartnerTier.REGULAR);
  final ListedStore far = new ListedStore(UUID.randomUUID(), UUID.randomUUID(), "عصائر حلب", OTHER_CITY, "حلب", new BigDecimal("10"), PartnerTier.REGULAR);
  final Product kunafa = product(near, SWEETS, "كنافة", 30_000);
  final Product juice = product(far, DRINKS, "عصير", 10_000);

  static Product product(ListedStore store, UUID category, String name, long price) {
    return new Product(UUID.randomUUID(), UUID.randomUUID(), store.id(), store.partnerId(), category, name, null, price,
        "SYP", null, 600, false, null, ReviewStatus.APPROVED, null, true, 1, CREATED, CREATED);
  }

  static final InMemorySharedCache SHARED = new InMemorySharedCache();

  @TestConfiguration
  static class Stub {
    /** Same bean name as the production cache, so it replaces it. */
    @Bean SharedCache sharedCache() {
      return SHARED;
    }

    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/top_discounts_http_only", "unused", "unused");
    }
  }

  static Path pem(String label, byte[] der) throws Exception {
    Path file = Files.createTempFile("jovx-top-discounts-", ".pem");
    String body = Base64.getMimeEncoder(64, new byte[] {'\n'}).encodeToString(der);
    Files.writeString(file, "-----BEGIN " + label + "-----\n" + body + "\n-----END " + label + "-----\n");
    file.toFile().deleteOnExit();
    return file;
  }

  @DynamicPropertySource
  static void properties(DynamicPropertyRegistry r) throws Exception {
    var generator = KeyPairGenerator.getInstance("RSA");
    generator.initialize(2048);
    KeyPair keys = generator.generateKeyPair();
    Path publicKey = pem("PUBLIC KEY", keys.getPublic().getEncoded());
    Path privateKey = pem("PRIVATE KEY", keys.getPrivate().getEncoded());
    r.add("jovx.security.jwt.public-key", () -> publicKey.toUri().toString());
    r.add("jovx.security.jwt.private-key", () -> privateKey.toUri().toString());
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/top_discounts_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
    r.add("jovx.cache.redis-url", () -> ""); // the shared cache is the in-memory stand-in below
  }

  @BeforeEach
  void twoStoresInTwoCities() {
    SHARED.invalidate("catalog:top-discounts:v1"); // one test's stand-in answers never reach another test
    when(partners.listedStores()).thenReturn(List.of(near, far));
    when(repository.categories(false)).thenReturn(List.of(new Category(SWEETS, "حلويات", 1, true), new Category(DRINKS, "مشروبات", 2, true)));
    when(repository.images(anyCollection())).thenReturn(Map.of());
    // 17.5% in the member's city, 40% elsewhere.
    when(repository.topOffers(any(), any(), any(), any()))
        .thenReturn(List.of(new TopOffer(kunafa, 24_750, CITY), new TopOffer(juice, 6_000, OTHER_CITY)));
  }

  HttpResponse<String> send(String method, String path) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).timeout(Duration.ofSeconds(20))
        .method(method, HttpRequest.BodyPublishers.noBody()).build();
    return client.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  String item(Product p, ListedStore store, String category, long memberPrice, int percent) {
    return "{\"productId\":\"" + p.id() + "\",\"name\":\"" + p.name() + "\",\"storeId\":\"" + store.id() + "\",\"storeName\":\""
        + store.name() + "\",\"categoryId\":\"" + p.categoryId() + "\",\"categoryName\":\"" + category + "\",\"priceAmount\":"
        + p.priceAmount() + ",\"memberPriceAmount\":" + memberPrice + ",\"currency\":\"SYP\",\"discountPercent\":" + percent
        + ",\"points\":600,\"imageUrls\":[],\"featured\":false}";
  }

  @Test
  void aGuestGetsTheRankedListWithEveryFieldOfTheHomeCard() throws Exception {
    String sweets = item(kunafa, near, "حلويات", 24_750, 17), drinks = item(juice, far, "مشروبات", 6_000, 40);

    var everywhere = send("GET", TOP);
    assertEquals(200, everywhere.statusCode(), everywhere.body());
    assertEquals("{\"items\":[" + drinks + "," + sweets + "]}", everywhere.body(), "40% before 17.5%");

    var inCity = send("GET", TOP + "?cityId=" + CITY);
    assertEquals("{\"items\":[" + drinks + "," + sweets + "]}", inCity.body(),
        "two partners fit in the list whatever the city; the list is always shown biggest discount first");
    assertEquals("{\"items\":[" + drinks + "]}", send("GET", TOP + "?cityId=" + CITY + "&limit=1").body(), "the first place of the same list");
    assertEquals(everywhere.body(), send("GET", TOP + "?cityId=" + UUID.randomUUID() + "&limit=8").body());

    verify(repository, atLeastOnce()).topOffers(List.of(near.id(), far.id()),
        List.of(new BigDecimal("10"), new BigDecimal("10")), List.of(CITY, OTHER_CITY), new BigDecimal("5"));
    verifyNoInteractions(sessions);
  }

  @Test
  void theListIsServedFromTheSharedCacheUntilAPartnerListingChangeDropsIt() throws Exception {
    String first = send("GET", TOP).body();
    when(repository.topOffers(any(), any(), any(), any())).thenReturn(List.of(new TopOffer(kunafa, 24_750, CITY)));
    assertEquals(first, send("GET", TOP).body(), "the stored candidates");
    assertEquals(first, send("GET", TOP + "?cityId=" + OTHER_CITY).body(), "ranked per request from the same candidates");
    verify(repository, times(1)).topOffers(any(), any(), any(), any());

    events.publishEvent(new PartnerListingChanged()); // what the partners module publishes when a store is suspended

    assertEquals("{\"items\":[" + item(kunafa, near, "حلويات", 24_750, 17) + "]}", send("GET", TOP).body());
    verify(repository, times(2)).topOffers(any(), any(), any(), any());
  }

  @Test
  void limitOutsideOneToEightAndUnreadableValuesAreRefused() throws Exception {
    for (String bad : List.of("?limit=0", "?limit=9", "?limit=-1"))
      assertError(400, "INVALID_QUERY", send("GET", TOP + bad));
    assertEquals(400, send("GET", TOP + "?limit=many").statusCode());
    assertEquals(400, send("GET", TOP + "?cityId=damascus").statusCode());
    verify(repository, never()).topOffers(any(), any(), any(), any());
  }

  @Test
  void onlyReadingTheListIsPublic() throws Exception {
    for (String method : List.of("POST", "PUT", "DELETE"))
      assertEquals(401, send(method, TOP).statusCode(), method);
    assertEquals(401, send("GET", "/api/v1/public/home").statusCode());
    assertEquals(401, send("GET", TOP + "/more").statusCode());
    verifyNoInteractions(repository);
  }

  @Test
  void thePublicSearchSortsByDiscountPercentAndShowsCategoryAndPercent() throws Exception {
    when(repository.search(any(), any(), any(), any(), any()))
        .thenReturn(new SearchPage(1, List.of(new SearchHit(kunafa, 24_750))));

    var page = send("GET", "/api/v1/public/products?sort=DISCOUNT_PERCENT_DESC");

    assertEquals(200, page.statusCode(), page.body());
    assertTrue(page.body().contains("\"categoryId\":\"" + SWEETS + "\",\"categoryName\":\"حلويات\""), page.body());
    assertTrue(page.body().contains("\"memberPriceAmount\":24750,\"discountPercent\":17,"), page.body());
    var query = ArgumentCaptor.forClass(ProductSearch.class);
    verify(repository).search(any(), any(), any(), query.capture(), any());
    assertEquals(ProductSort.DISCOUNT_PERCENT_DESC, query.getValue().sort());
    assertFalse(query.getValue().inStockOnly(), "an order only: no floor, no stock rule of the Home list");
  }
}
