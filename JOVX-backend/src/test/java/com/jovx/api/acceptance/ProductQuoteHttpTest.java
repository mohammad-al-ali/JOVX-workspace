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
 * POST /api/v1/partner/products/quote over real HTTP: the real security filter chain, bean validation, the real
 * service and error mapping. Without a database: the catalog repository, the partner lookup and the session checks are
 * stand-ins. The partner's minimum discount is 10%.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class ProductQuoteHttpTest {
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
  final UUID owner = UUID.randomUUID(), employee = UUID.randomUUID(), partnerId = UUID.randomUUID();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/product_quote_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-product-quote-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/product_quote_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  static final String QUOTE = "/api/v1/partner/products/quote";

  @BeforeEach
  void aPartnerWithATenPercentMinimumDiscount() {
    reset(repository, partners, sessions);
    var partner = new PartnerRef(partnerId, "ACTIVE", "متجر", new BigDecimal("10"), PartnerTier.REGULAR, null);
    when(partners.ownedBy(owner)).thenReturn(Optional.of(partner));
    when(partners.employerOf(employee)).thenReturn(Optional.of(partner));
  }

  String token(UUID subject, String role, String... authorities) throws Exception {
    var all = new ArrayList<String>(List.of("ROLE_" + role));
    all.addAll(List.of(authorities));
    when(sessions.authorities(any())).thenReturn(all);
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(subject.toString())
        .claim("sid", UUID.randomUUID().toString()).claim("token_use", "access").claim("role", role)
        .jwtID(UUID.randomUUID().toString()).issueTime(Date.from(now)).notBeforeTime(Date.from(now))
        .expirationTime(Date.from(now.plusSeconds(300))).build();
    var jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claims);
    jwt.sign(new RSASSASigner((RSAPrivateKey) KEYS.getPrivate()));
    return jwt.serialize();
  }

  HttpResponse<String> post(String json, String token) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + QUOTE)).timeout(Duration.ofSeconds(20))
        .header("Content-Type", "application/json");
    if (token != null) request.header("Authorization", "Bearer " + token);
    return client.send(request.POST(HttpRequest.BodyPublishers.ofString(json)).build(),
        HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static JsonNode ok(HttpResponse<String> response) {
    assertEquals(200, response.statusCode(), response.body());
    return JSON.readTree(response.body());
  }

  static void assertRefused(HttpResponse<String> response, int status, String code) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals(code, JSON.readTree(response.body()).path("code").asString(), response.body());
  }

  @Test
  void theOwnerGetsTheAutomaticMemberPriceTheDiscountAndTheMinimumPoints() throws Exception {
    var quote = ok(post("{\"priceAmount\":10000}", token(owner, "PARTNER")));
    assertEquals(9_000, quote.path("memberPriceAmount").asLong());
    assertEquals(10, quote.path("discountPercent").asInt());
    assertEquals(200, quote.path("minimumPoints").asLong());
    assertEquals(200, quote.path("points").asLong(), "no points typed: the minimum");
    assertEquals(200, quote.path("memberPoints").asLong(), "a regular partner's member earns the stored points");
    var rounded = ok(post("{\"priceAmount\":12345,\"memberPriceAmount\":null,\"points\":null}", token(owner, "PARTNER")));
    assertEquals(11_111, rounded.path("memberPriceAmount").asLong(), "half up, as when the product is saved");
    assertEquals(247, rounded.path("minimumPoints").asLong());
    verifyNoInteractions(repository);
  }

  @Test
  void aCustomMemberPriceAndTypedPointsAreKeptAndTheDiscountIsRoundedDown() throws Exception {
    var quote = ok(post("{\"priceAmount\":10000,\"memberPriceAmount\":8210,\"points\":900}", token(owner, "PARTNER")));
    assertEquals(8_210, quote.path("memberPriceAmount").asLong());
    assertEquals(17, quote.path("discountPercent").asInt(), "17.9 shows 17, as the customer-facing product");
    assertEquals(900, quote.path("points").asLong());
    assertEquals(200, quote.path("minimumPoints").asLong());
    assertEquals(100, ok(post("{\"priceAmount\":500,\"memberPriceAmount\":0}", token(owner, "PARTNER"))).path("discountPercent").asInt(),
        "a free member price is allowed as in create");
  }

  @Test
  void theSameRefusalsAsSavingTheProduct() throws Exception {
    assertRefused(post("{\"priceAmount\":10000,\"memberPriceAmount\":9500}", token(owner, "PARTNER")), 400,
        "MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT");
    assertRefused(post("{\"priceAmount\":10000,\"points\":199}", token(owner, "PARTNER")), 400, "POINTS_BELOW_MINIMUM");
    assertRefused(post("{\"priceAmount\":1000000000001}", token(owner, "PARTNER")), 400, "INVALID_REQUEST");
    for (String bad : List.of("{}", "{\"priceAmount\":0}", "{\"priceAmount\":-5}", "{\"priceAmount\":100,\"points\":-1}",
        "{\"priceAmount\":100,\"memberPriceAmount\":-1}"))
      assertEquals(400, post(bad, token(owner, "PARTNER")).statusCode(), bad);
  }

  @Test
  void anEmployeeNeedsCatalogSubmitAndOtherRolesAndGuestsAreRefused() throws Exception {
    assertEquals(200, post("{\"priceAmount\":10000}", token(employee, "PARTNER_EMPLOYEE", "catalog.submit")).statusCode());
    assertEquals(403, post("{\"priceAmount\":10000}", token(employee, "PARTNER_EMPLOYEE", "catalog.read")).statusCode());
    assertEquals(401, post("{\"priceAmount\":10000}", null).statusCode());
    for (String role : List.of("MEMBER", "FAMILY_MEMBER", "ADMIN"))
      assertEquals(403, post("{\"priceAmount\":10000}", token(UUID.randomUUID(), role)).statusCode(), role);
  }
}
