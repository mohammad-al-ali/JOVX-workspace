package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.partners.model.PartnerModels.DirectoryRow;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.partners.service.PartnerLookupService;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.*;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * The public stores list, the Home featured partners and the administration tier route over real HTTP: security
 * filter chain, parameter binding, the real services and error mapping. Without a database: the partner and catalog
 * repositories are stand-ins, so the SQL itself is covered only by PartnerJourneyTest (needs PostgreSQL).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class PartnerTierHttpTest {
  static final String STORES = "/api/v1/public/stores", HOME = "/api/v1/public/home/featured-partners";
  static final JsonMapper JSON = JsonMapper.builder().build();
  static final UUID CITY = UUID.fromString("11111111-1111-4111-8111-111111111111");
  static final UUID CATEGORY = UUID.fromString("33333333-3333-4333-8333-333333333333");
  /** Far enough ahead that today's real date never expires these tiers. */
  static final LocalDate UNTIL = LocalDate.now(ZoneId.of("Asia/Damascus")).plusYears(1);
  @LocalServerPort int port;
  @Autowired com.jovx.api.partners.service.PartnerDirectoryService directory;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean PartnerRepository partnerRepository;
  @MockitoBean CatalogRepository catalogRepository;
  @MockitoBean PartnerLookupService lookup;
  @MockitoBean com.jovx.api.ratings.repository.RatingRepository ratings;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final List<DirectoryRow> rows = new ArrayList<>();

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/partner_tier_http_only", "unused", "unused");
    }
  }

  static Path pem(String label, byte[] der) throws Exception {
    Path file = Files.createTempFile("jovx-partner-tier-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/partner_tier_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
    r.add("jovx.cache.redis-url", () -> "");
  }

  DirectoryRow store(String name, int partner, String tier, LocalDate until, String discount) {
    var row = new DirectoryRow(UUID.randomUUID(), new UUID(1, partner), name, CATEGORY, "مطاعم", new BigDecimal(discount),
        tier, until, tier == null ? null : Instant.parse("2026-01-01T00:00:00Z").plusSeconds(partner * 86_400L),
        "+963944000000", CITY, "دمشق", "المزة", "شارع 1", new BigDecimal("33.51"), new BigDecimal("36.29"), "وصف", "+963944111111");
    rows.add(row);
    return row;
  }

  @BeforeEach
  void aGoldPartnerWithTwoStoresASilverOneAndARegularOne() {
    rows.clear();
    store("ذهبي أ", 1, "GOLD", UNTIL, "10");
    store("ذهبي ب", 1, "GOLD", UNTIL, "10");
    store("فضي", 2, "SILVER", UNTIL, "12");
    store("عادي", 3, null, null, "30");
    when(partnerRepository.directoryRows(any(), any(), any(), any())).thenReturn(rows);
    when(partnerRepository.hoursOf(any())).thenReturn(Map.of());
    // The one-store read sees what the list sees; a store missing from rows is one the list hides.
    when(partnerRepository.directoryRow(any())).thenAnswer(call ->
        rows.stream().filter(r -> r.id().equals(call.getArgument(0))).findFirst());
  }

  HttpResponse<String> send(String method, String path) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).timeout(Duration.ofSeconds(20))
        .header("Content-Type", "application/json")
        .method(method, HttpRequest.BodyPublishers.ofString("PUT".equals(method) ? "{\"tier\":\"GOLD\",\"expiresOn\":\"2099-01-01\"}" : ""))
        .build();
    return client.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  @Test
  void aGuestReadsTheListWithTheTierFieldsThePartnerIdAndItsRating() throws Exception {
    var response = send("GET", STORES);
    assertEquals(200, response.statusCode(), response.body());
    JsonNode body = JSON.readTree(response.body());
    assertEquals(4, body.get("total").asInt());
    assertEquals(0, body.get("offset").asInt());
    assertEquals(20, body.get("limit").asInt());
    assertEquals(LocalDate.now(ZoneId.of("Asia/Damascus")).toString(), body.get("day").asText());
    var items = body.get("items");
    assertEquals(4, items.size());
    var tiers = new ArrayList<String>();
    items.forEach(i -> tiers.add(i.get("tier").asText()));
    assertEquals(List.of("GOLD", "GOLD", "SILVER", "REGULAR"), tiers);
    var first = items.get(0);
    assertEquals(8, first.get("pointsPercent").asInt());
    assertTrue(first.has("logoUrl") && first.get("logoUrl").isNull());
    assertTrue(first.has("distanceMeters") && first.get("distanceMeters").isNull());
    assertEquals("مطاعم", first.get("category").asText());
    assertEquals("المزة", first.get("addressName").asText());
    assertTrue(first.get("hours").isArray());
    // Since partner ratings (owner decision 2026-12-04) the partner id is public: the ratings route needs it.
    assertEquals(new UUID(1, 1).toString(), first.get("partnerId").asText());
    assertTrue(first.get("ratingAverage").isNull(), "no visible rating yet");
    assertEquals(0, first.get("ratingCount").asInt());
    verifyNoInteractions(sessions);
  }

  @Test
  void anExplicitSortIsHonouredWithoutTierPriority() throws Exception {
    var body = JSON.readTree(send("GET", STORES + "?sort=DISCOUNT_DESC&lat=33.5&lng=36.3").body());
    assertEquals("عادي", body.get("items").get(0).get("name").asText());
    assertTrue(body.get("items").get(0).get("distanceMeters").isInt());
  }

  @Test
  void theRandomSortWithASeedKeepsOneStableOrderAndEveryStore() throws Exception {
    var first = JSON.readTree(send("GET", STORES + "?sort=RANDOM&seed=7").body());
    var again = JSON.readTree(send("GET", STORES + "?sort=RANDOM&seed=7").body());
    assertEquals(4, first.get("total").asInt());
    assertEquals(first.get("items"), again.get("items"), "the same seed gives the same list");
    var names = new ArrayList<String>();
    first.get("items").forEach(i -> names.add(i.get("name").asText()));
    assertEquals(Set.of("ذهبي أ", "ذهبي ب", "فضي", "عادي"), new HashSet<>(names));
    assertTrue(Math.abs(names.indexOf("ذهبي أ") - names.indexOf("ذهبي ب")) == 1, "a partner's stores stay together");
    var paged = JSON.readTree(send("GET", STORES + "?sort=RANDOM&seed=7&limit=2&offset=2").body());
    assertEquals(first.get("items").get(2), paged.get("items").get(0));
    assertEquals(200, send("GET", STORES + "?sort=NAME&seed=0").statusCode(), "ignored with another sort");
    assertEquals(200, send("GET", STORES + "?sort=RANDOM&seed=2147483647").statusCode());
  }

  @Test
  void theRandomSortNeedsASeedInRange() throws Exception {
    for (String bad : List.of("?sort=RANDOM", "?sort=RANDOM&seed=-1", "?sort=RANDOM&seed=2147483648", "?sort=RANDOM&seed=abc",
        "?sort=RANDOM&seed=1.5", "?sort=RANDOM&seed=99999999999999999999", "?sort=NAME&seed=2147483648",
        "?seed=-1", "?seed=x"))
      assertError(400, "INVALID_QUERY", send("GET", STORES + bad));
    verify(partnerRepository, never()).directoryRows(any(), any(), any(), any());
  }

  @Test
  void theTierFilterAndPagingReachTheService() throws Exception {
    var featured = JSON.readTree(send("GET", STORES + "?tier=FEATURED&limit=2&offset=1").body());
    assertEquals(3, featured.get("total").asInt());
    assertEquals(2, featured.get("items").size());
    assertEquals(2, featured.get("limit").asInt());
    assertEquals(1, featured.get("offset").asInt());
  }

  @Test
  void textGoesToTheCatalogAndTheStoreRepository() throws Exception {
    var selling = Set.of(UUID.randomUUID());
    when(catalogRepository.storesSellingName("شاورما")).thenReturn(selling);
    assertEquals(200, send("GET", STORES + "?q=" + java.net.URLEncoder.encode("شاورما", StandardCharsets.UTF_8)).statusCode());
    verify(partnerRepository).directoryRows(eq("شاورما"), any(), any(), eq(selling));
  }

  @Test
  void badQueriesAnswerInvalidQuery() throws Exception {
    for (String bad : List.of("?sort=CHEAPEST", "?tier=PLATINUM", "?limit=0", "?limit=51", "?offset=-1", "?offset=10001",
        "?sort=NEAREST", "?lat=33.5", "?lng=36.3", "?sort=NEAREST&lat=33.5", "?q=" + "x".repeat(101)))
      assertError(400, "INVALID_QUERY", send("GET", STORES + bad));
    for (String bad : List.of("?limit=many", "?cityId=damascus", "?categoryId=x", "?lat=north&lng=36", "?offset=1.5"))
      assertError(400, "INVALID_QUERY", send("GET", STORES + bad));
    assertError(400, "INVALID_QUERY", send("GET", STORES + "?q=%00"));
    assertError(400, "INVALID_QUERY", send("GET", STORES + "?q=a%09b"));
    verify(partnerRepository, never()).directoryRows(any(), any(), any(), any());
  }

  @Test
  void theHomeSectionHasOneCardPerGoldPartnerOnly() throws Exception {
    var response = send("GET", HOME);
    assertEquals(200, response.statusCode(), response.body());
    var items = JSON.readTree(response.body()).get("items");
    assertEquals(1, items.size(), "the silver partner is left out");
    assertEquals("GOLD", items.get(0).get("tier").asText());
    assertEquals(2, items.get(0).get("storeCount").asInt());
    assertTrue(items.get(0).has("storeId"));
    assertEquals(new UUID(1, 1).toString(), items.get(0).get("partnerId").asText());
    assertTrue(items.get(0).get("ratingAverage").isNull());
  }

  @Test
  void theHomeCardsCarryTheDistanceOnlyWhenAPositionIsSent() throws Exception {
    var without = JSON.readTree(send("GET", HOME).body()).get("items");
    assertEquals(1, without.size());
    assertTrue(without.get(0).has("distanceMeters") && without.get(0).get("distanceMeters").isNull());

    var response = send("GET", HOME + "?lat=33.5&lng=36.3");
    assertEquals(200, response.statusCode(), response.body());
    var with = JSON.readTree(response.body()).get("items");
    assertEquals(1, with.size());
    int expected = com.jovx.api.partners.model.PartnerTiers.haversine(33.5, 36.3, 33.51, 36.29);
    assertEquals(expected, with.get(0).get("distanceMeters").asInt());
    assertTrue(with.get(0).get("distanceMeters").isInt());
    // Same card in every other respect: the position decides nothing but the distance.
    var stripped = (tools.jackson.databind.node.ObjectNode) with.get(0).deepCopy();
    stripped.remove("distanceMeters");
    var plain = (tools.jackson.databind.node.ObjectNode) without.get(0).deepCopy();
    plain.remove("distanceMeters");
    assertEquals(plain, stripped);
    // The position is not part of the read from the repository, with the city and without.
    verify(partnerRepository, times(2)).directoryRows(null, null, null, Set.of());
    assertEquals(200, send("GET", HOME + "?cityId=" + CITY + "&limit=3&lat=33.5&lng=36.3").statusCode());
    verify(partnerRepository).directoryRows(null, CITY, null, Set.of());
  }

  @Test
  void theHomePositionIsCheckedLikeTheStoresListAndAnswersInvalidQuery() throws Exception {
    for (String bad : List.of("?lat=33.5", "?lng=36.3", "?lat=90.1&lng=36", "?lat=33&lng=-180.5", "?lat=NaN&lng=36",
        "?lat=north&lng=36", "?lat=33&lng=east", "?lat=1e999&lng=36")) {
      var home = send("GET", HOME + bad);
      assertError(400, "INVALID_QUERY", home);
      assertEquals(send("GET", STORES + bad).body(), home.body(), bad);
    }
    verify(partnerRepository, never()).directoryRows(any(), any(), any(), any());
    assertEquals(200, send("GET", HOME + "?lat=-90&lng=180").statusCode());
  }

  @Test
  void theHomeAnswerIsNotCachedBySharedCaches() throws Exception {
    // Nothing caches this route on the server; the security chain marks the answer no-store, so no proxy or browser
    // cache can hand one caller's distances to another.
    for (String query : List.of("", "?lat=33.5&lng=36.3")) {
      var control = send("GET", HOME + query).headers().firstValue("Cache-Control").orElse("");
      assertTrue(control.contains("no-store"), "Cache-Control: " + control);
    }
  }

  @Test
  void theHomeLimitMustStillBeOneToSix() throws Exception {
    assertEquals(1, JSON.readTree(send("GET", HOME + "?limit=1").body()).get("items").size());
    for (String bad : List.of("?limit=0", "?limit=7"))
      assertError(400, "INVALID_QUERY", send("GET", HOME + bad));
    assertError(400, "INVALID_QUERY", send("GET", HOME + "?limit=six"));
    assertError(400, "INVALID_QUERY", send("GET", HOME + "?cityId=x"));
  }

  @Test
  void anExpiredTierIsRegularWithNoWrite() throws Exception {
    rows.clear();
    store("منتهي", 7, "GOLD", LocalDate.now(ZoneId.of("Asia/Damascus")).minusDays(1), "10");
    var items = JSON.readTree(send("GET", STORES).body()).get("items");
    assertEquals("REGULAR", items.get(0).get("tier").asText());
    assertEquals(2, items.get(0).get("pointsPercent").asInt());
    assertEquals(0, JSON.readTree(send("GET", HOME).body()).get("items").size());
    verify(partnerRepository, never()).setTier(any(), any(), any(), any());
  }

  @Test
  void theOldFlatListStillAnswersAndNothingBesidesReadingIsPublic() throws Exception {
    assertEquals(200, send("GET", "/api/v1/public/partners").statusCode());
    for (String path : List.of(STORES, HOME))
      for (String method : List.of("POST", "PUT", "DELETE"))
        assertEquals(401, send(method, path).statusCode(), method + " " + path);
    assertEquals(401, send("GET", "/api/v1/public/home").statusCode());
  }

  @Test
  void theAdministrationTierRouteNeedsASession() throws Exception {
    assertEquals(401, send("PUT", "/api/v1/admin/partners/" + UUID.randomUUID() + "/tier").statusCode());
    verify(partnerRepository, never()).setTier(any(), any(), any(), any());
  }

  // ---- one store ----

  JsonNode listedStore(DirectoryRow row, String query) throws Exception {
    for (var item : JSON.readTree(send("GET", STORES + query).body()).get("items"))
      if (item.get("id").asText().equals(row.id().toString())) return item;
    return fail("the list does not show " + row.name());
  }

  @Test
  void aGuestReadsOneStoreAndItIsTheItemTheListHasForIt() throws Exception {
    for (var row : List.copyOf(rows)) {
      var response = send("GET", STORES + "/" + row.id());
      assertEquals(200, response.statusCode(), response.body());
      assertEquals(listedStore(row, ""), JSON.readTree(response.body()), row.name());
    }
    var first = JSON.readTree(send("GET", STORES + "/" + rows.getFirst().id()).body());
    assertTrue(first.get("distanceMeters").isNull());
    assertEquals(new UUID(1, 1).toString(), first.get("partnerId").asText());
    assertEquals("+963944000000", first.get("contactPhone").asText());
    assertEquals("+963944111111", first.get("whatsappPhone").asText(), "the partner's phone, not the store's");
    assertEquals("GOLD", first.get("tier").asText());
    verifyNoInteractions(sessions);
  }

  @Test
  void oneStoreWithLatAndLngHasItsDistanceAsTheListHasIt() throws Exception {
    var row = rows.get(2);
    var response = send("GET", STORES + "/" + row.id() + "?lat=33.5&lng=36.3");
    assertEquals(200, response.statusCode(), response.body());
    var item = JSON.readTree(response.body());
    assertTrue(item.get("distanceMeters").isInt());
    assertEquals(listedStore(row, "?lat=33.5&lng=36.3"), item);
  }

  @Test
  void anUnknownStoreAndAStoreTheListHidesAreNotFoundForAGuest() throws Exception {
    assertError(404, "STORE_NOT_FOUND", send("GET", STORES + "/" + UUID.randomUUID()));
    var hidden = rows.removeLast();
    assertError(404, "STORE_NOT_FOUND", send("GET", STORES + "/" + hidden.id()));
    assertEquals(3, JSON.readTree(send("GET", STORES).body()).get("total").asInt());
    assertEquals("no-store", send("GET", STORES + "/" + hidden.id()).headers().firstValue("Cache-Control").orElse(""));
  }

  @Test
  void oneStoreRefusesBadQueriesLikeTheList() throws Exception {
    var id = rows.getFirst().id();
    for (String bad : List.of("?lat=33.5", "?lng=36.3", "?lat=91&lng=36.3", "?lat=33.5&lng=181", "?lat=north&lng=36"))
      assertError(400, "INVALID_QUERY", send("GET", STORES + "/" + id + bad));
    assertError(400, "INVALID_QUERY", send("GET", STORES + "/not-an-id"));
    verify(partnerRepository, never()).directoryRow(any());
  }

  @Test
  void oneStoreIsReadOnlyAndAnswersTheListsSecurity() throws Exception {
    var path = STORES + "/" + rows.getFirst().id();
    for (String method : List.of("POST", "PUT", "DELETE"))
      assertEquals(401, send(method, path).statusCode(), method);
    assertEquals(200, send("GET", path).statusCode());
  }

  @Test
  void whatsappPhoneIsThePartnersOwnContactPhoneInTheListAndInTheStoreRead() throws Exception {
    rows.clear();
    var withNumber = store("مع رقم", 1, null, null, "10");
    var sibling = store("فرع آخر", 1, null, null, "10");
    var none = store("بلا رقم", 2, null, null, "10");
    var storeOnly = store("رقم المتجر فقط", 3, null, null, "10");
    var partnerPhones = Map.of(new UUID(1, 1), "+201001234567");
    rows.replaceAll(r -> new DirectoryRow(r.id(), r.partnerId(), r.name(), r.categoryId(), r.category(),
        r.discountPercent(), r.tier(), r.tierUntil(), r.tierSince(), r.contactPhone(), r.cityId(), r.cityName(),
        r.addressName(), r.addressDetails(), r.latitude(), r.longitude(), r.description(),
        partnerPhones.get(r.partnerId())));
    var expected = new HashMap<UUID, String>();
    expected.put(withNumber.id(), "+201001234567");
    expected.put(sibling.id(), "+201001234567");
    expected.put(none.id(), null);
    expected.put(storeOnly.id(), null);
    var listResponse = send("GET", STORES);
    assertEquals(200, listResponse.statusCode(), listResponse.body());
    var items = JSON.readTree(listResponse.body()).get("items");
    assertEquals(4, items.size());
    for (var item : items) {
      var id = UUID.fromString(item.get("id").asText());
      assertTrue(item.has("whatsappPhone"), "always sent");
      assertEquals(expected.get(id), item.get("whatsappPhone").isNull() ? null : item.get("whatsappPhone").asText());
      // The store's own phone is still sent as stored and never feeds whatsappPhone.
      assertEquals("+963944000000", item.get("contactPhone").asText());
      var one = JSON.readTree(send("GET", STORES + "/" + id).body());
      assertEquals(item, one);
    }
  }

  @Test
  void noPublicResponseCarriesTheLoginPhoneOrTheOwnerAccount() throws Exception {
    for (String body : List.of(send("GET", STORES).body(), send("GET", STORES + "/" + rows.getFirst().id()).body(),
        send("GET", HOME).body())) {
      var text = body.toLowerCase(Locale.ROOT);
      for (String forbidden : List.of("\"phone\"", "accountid", "ownername", "loginphone"))
        assertFalse(text.contains(forbidden), forbidden + " in " + body);
    }
  }
}
