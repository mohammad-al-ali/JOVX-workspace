package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.partners.api.PartnerRatingSummaries;
import com.jovx.api.partners.api.StoreProductSearch;
import com.jovx.api.partners.model.PartnerModels.DirectoryRow;
import com.jovx.api.partners.repository.PartnerFavouriteRepository;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.security.api.MemberAccountErasure;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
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
 * The partner favourite routes and the member stores list over real HTTP: security filter chain, JWT decoder, method
 * security, error mapping and JSON shapes. Without a database: the session service, the repositories and the
 * transaction manager are stand-ins; PartnerJourneyTest covers the SQL against PostgreSQL.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class PartnerFavouriteHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final JsonMapper JSON = JsonMapper.builder().build();
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean PartnerFavouriteRepository favourites;
  @MockitoBean PartnerRepository directoryRows;
  @MockitoBean StoreProductSearch products;
  @MockitoBean PartnerRatingSummaries ratings;
  @MockitoBean NotificationRepository notifications;
  @MockitoBean AccountDirectory directory;
  @MockitoBean(extraInterfaces = MemberAccountErasure.class) ErasedAccounts erased;
  @TestBean(name = "partnerTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID holder = UUID.randomUUID(), family = UUID.randomUUID(), employee = UUID.randomUUID();
  final UUID gold = UUID.randomUUID(), other = UUID.randomUUID();
  final String favourite = "/api/v1/member/partners/" + gold + "/favourite";
  final String ids = "/api/v1/member/partner-favourites";
  final String list = "/api/v1/member/stores?sort=NAME&limit=50";

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/favourite_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-favourites-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/favourite_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  DirectoryRow store(String name, UUID partner) {
    return new DirectoryRow(UUID.randomUUID(), partner, name, UUID.randomUUID(), "مطاعم", BigDecimal.TEN, null, null,
        null, null, UUID.randomUUID(), "دمشق", "المزة", null, null, null, null, null);
  }

  @BeforeEach
  void twoPartnersWithThreeStores() {
    reset(favourites);
    when(directoryRows.directoryRows(any(), any(), any(), any())).thenReturn(
        List.of(store("ب 1", gold), store("ب 2", gold), store("ت", other)));
    when(directoryRows.hoursOf(any())).thenReturn(Map.of());
    when(ratings.summaries(any())).thenReturn(Map.of());
    when(favourites.partnersOf(holder)).thenReturn(Set.of(gold));
    when(favourites.partnersOf(family)).thenReturn(Set.of(other));
    when(favourites.listed(gold)).thenReturn(true);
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

  HttpResponse<String> send(String method, String path, String token) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).timeout(Duration.ofSeconds(20));
    if (token != null) request.header("Authorization", "Bearer " + token);
    request.method(method, HttpRequest.BodyPublishers.noBody());
    return client.send(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static void assertStatus(int status, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.uri() + " " + response.body());
  }

  static List<String> names(JsonNode page) {
    var out = new ArrayList<String>();
    for (var item : page.path("items")) out.add(item.path("name").asString());
    return out;
  }

  @Test
  void onlySignedInMembersAndFamilyAccountsHaveFavourites() throws Exception {
    var routes = List.of(List.of("GET", list), List.of("GET", ids), List.of("PUT", favourite),
        List.of("DELETE", favourite));
    for (var route : routes) {
      assertStatus(401, send(route.get(0), route.get(1), null));
      for (String role : List.of("PARTNER", "ADMIN", "PARTNER_EMPLOYEE"))
        assertStatus(403, send(route.get(0), route.get(1), token(employee, role)));
    }
    verifyNoInteractions(favourites);
    assertStatus(204, send("PUT", favourite, token(holder, "MEMBER")));
    assertStatus(204, send("PUT", favourite, token(family, "FAMILY_MEMBER")));
    assertStatus(200, send("GET", list, token(family, "FAMILY_MEMBER")));
    assertStatus(200, send("GET", ids, token(holder, "MEMBER")));
    assertStatus(200, send("GET", ids, token(family, "FAMILY_MEMBER")));
  }

  @Test
  void theIdsOfTheFavouritesFollowMarkingAndDroppingAndEachAccountHasItsOwn() throws Exception {
    // A stand-in for the table: the marks of each account, changed by the routes under test.
    Map<UUID, Set<UUID>> marks = new HashMap<>();
    doAnswer(call -> {
      marks.computeIfAbsent(call.<UUID>getArgument(0), k -> new HashSet<>()).add(call.<UUID>getArgument(1));
      return null;
    }).when(favourites).add(any(), any(), any());
    doAnswer(call -> {
      marks.getOrDefault(call.<UUID>getArgument(0), new HashSet<>()).remove(call.<UUID>getArgument(1));
      return null;
    }).when(favourites).remove(any(), any());
    when(favourites.partnersOf(any())).thenAnswer(call -> Set.copyOf(marks.getOrDefault(call.<UUID>getArgument(0), Set.of())));

    var none = send("GET", ids, token(holder, "MEMBER"));
    assertStatus(200, none);
    assertEquals("{\"partnerIds\":[]}", none.body(), "an account without favourites");

    assertStatus(204, send("PUT", favourite, token(holder, "MEMBER")));
    var marked = send("GET", ids, token(holder, "MEMBER"));
    assertStatus(200, marked);
    assertEquals("{\"partnerIds\":[\"" + gold + "\"]}", marked.body());
    assertEquals("{\"partnerIds\":[]}", send("GET", ids, token(family, "FAMILY_MEMBER")).body(),
        "a family account has its own list");

    assertStatus(204, send("DELETE", favourite, token(holder, "MEMBER")));
    var dropped = send("GET", ids, token(holder, "MEMBER"));
    assertStatus(200, dropped);
    assertEquals("{\"partnerIds\":[]}", dropped.body());
  }

  @Test
  void markingAPartnerTwiceIsOneIdempotentWriteAndDroppingAlwaysSucceeds() throws Exception {
    assertStatus(204, send("PUT", favourite, token(holder, "MEMBER")));
    assertStatus(204, send("PUT", favourite, token(holder, "MEMBER")));
    verify(favourites, times(2)).add(eq(holder), eq(gold), any());

    assertStatus(204, send("DELETE", favourite, token(holder, "MEMBER")));
    assertStatus(204, send("DELETE", favourite, token(holder, "MEMBER")));
    assertStatus(204, send("DELETE", "/api/v1/member/partners/" + UUID.randomUUID() + "/favourite", token(holder, "MEMBER")));
    verify(favourites, times(3)).remove(eq(holder), any());
  }

  @Test
  void aPartnerMembersCannotSeeAnswersPartnerNotFoundAndAMalformedIdIsABadRequest() throws Exception {
    UUID hidden = UUID.randomUUID();
    var response = send("PUT", "/api/v1/member/partners/" + hidden + "/favourite", token(holder, "MEMBER"));
    assertStatus(404, response);
    assertEquals("{\"code\":\"PARTNER_NOT_FOUND\",\"status\":404}", response.body());
    verify(favourites, never()).add(any(), any(), any());
    assertStatus(400, send("PUT", "/api/v1/member/partners/not-an-id/favourite", token(holder, "MEMBER")));
    assertStatus(400, send("DELETE", "/api/v1/member/partners/not-an-id/favourite", token(holder, "MEMBER")));
  }

  @Test
  void theMemberListTellsFavouritesPerAccountAndTheFavouritesOnlyFilterNarrowsIt() throws Exception {
    var mine = JSON.readTree(send("GET", list, token(holder, "MEMBER")).body());
    assertEquals(List.of("ب 1", "ب 2", "ت"), names(mine));
    assertEquals(List.of(true, true, false), mine.path("items").valueStream().map(i -> i.path("favourite").asBoolean()).toList());
    for (var item : mine.path("items")) assertTrue(item.path("favourite").isBoolean());

    var only = JSON.readTree(send("GET", list + "&favouritesOnly=true", token(holder, "MEMBER")).body());
    assertEquals(List.of("ب 1", "ب 2"), names(only));
    assertEquals(2, only.path("total").asLong());

    var familyOnly = JSON.readTree(send("GET", list + "&favouritesOnly=true", token(family, "FAMILY_MEMBER")).body());
    assertEquals(List.of("ت"), names(familyOnly), "a family account has its own list");
    assertEquals(0, JSON.readTree(send("GET", list + "&favouritesOnly=false", token(employee, "MEMBER")).body())
        .path("items").valueStream().filter(i -> i.path("favourite").asBoolean()).count(), "an account without favourites");

    assertStatus(400, send("GET", list + "&sort=CHEAPEST", token(holder, "MEMBER")));
    assertStatus(400, send("GET", list + "&favouritesOnly=maybe", token(holder, "MEMBER")));
  }

  @Test
  void theMemberListShufflesBySeedAfterNarrowingAndRejectsABadSeed() throws Exception {
    String random = "/api/v1/member/stores?limit=50&sort=RANDOM&seed=11";
    var all = JSON.readTree(send("GET", random, token(holder, "MEMBER")).body());
    assertEquals(3, all.path("total").asLong());
    assertEquals(all, JSON.readTree(send("GET", random, token(holder, "MEMBER")).body()), "the same seed, the same list");
    var only = JSON.readTree(send("GET", random + "&favouritesOnly=true", token(holder, "MEMBER")).body());
    assertEquals(2, only.path("total").asLong(), "narrowed first");
    assertEquals(Set.of("ب 1", "ب 2"), new HashSet<>(names(only)));
    assertEquals(List.of(true, true), only.path("items").valueStream().map(i -> i.path("favourite").asBoolean()).toList());

    for (String bad : List.of("sort=RANDOM", "sort=RANDOM&seed=-1", "sort=RANDOM&seed=2147483648", "sort=RANDOM&seed=abc",
        "sort=NAME&seed=2147483648")) {
      var response = send("GET", "/api/v1/member/stores?" + bad, token(holder, "MEMBER"));
      assertStatus(400, response);
      assertEquals("{\"code\":\"INVALID_QUERY\",\"status\":400}", response.body(), bad);
    }
    assertStatus(401, send("GET", random, null));
    assertStatus(403, send("GET", random, token(employee, "PARTNER")));
  }

  @Test
  void eachBadValueAloneIsInvalidQueryAndARepeatedParameterIsReadAsItsFirstValue() throws Exception {
    String base = "/api/v1/member/stores?favouritesOnly=true";
    for (String bad : List.of("limit=51", "limit=0", "offset=-1", "offset=10001", "sort=CHEAPEST", "tier=PLATINUM", "openNow=yes")) {
      var response = send("GET", base + "&" + bad, token(holder, "MEMBER"));
      assertStatus(400, response);
      assertEquals("{\"code\":\"INVALID_QUERY\",\"status\":400}", response.body(), bad);
    }
    // A repeated parameter binds its first value (and joins text values with a comma): limit=50 wins over limit=51.
    // The journey cases therefore state every parameter exactly once.
    assertStatus(200, send("GET", base + "&limit=50&limit=51", token(holder, "MEMBER")));
    assertStatus(400, send("GET", base + "&limit=51&limit=50", token(holder, "MEMBER")));
    assertStatus(200, send("GET", base + "&limit=1&offset=2", token(holder, "MEMBER")));
  }

  @Test
  void thePublicStoresListIsUnchangedAndCarriesNoFavouriteFlag() throws Exception {
    var response = send("GET", "/api/v1/public/stores?sort=NAME&limit=50", null);
    assertStatus(200, response);
    var page = JSON.readTree(response.body());
    assertEquals(List.of("ب 1", "ب 2", "ت"), names(page));
    for (var item : page.path("items")) assertFalse(item.has("favourite"), item.toString());
    verifyNoInteractions(favourites);
  }
}
