package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import com.jovx.api.membership.service.MemberAccessPolicy;
import com.jovx.api.membership.service.MemberRecordsService;
import com.jovx.api.partners.service.PartnerLookupService;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.points.api.PointsBalances;
import com.jovx.api.rewards.api.ReservedRewardPoints;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.jovx.api.wallets.api.WalletBalances;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.NoSuchAlgorithmException;
import java.security.interfaces.RSAPrivateKey;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Date;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * The points overview over real HTTP: security, method authorization and how each balance is classified. Without a
 * database: the module interfaces the report reads are stand-ins.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class PointsOverviewHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String URL = "/api/v1/admin/points/overview";

  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean WalletBalances wallets;
  @MockitoBean PointsBalances points;
  @MockitoBean ReservedRewardPoints reservations;
  @MockitoBean PartnerLookupService partners;
  @MockitoBean MemberRecordsService members;
  @MockitoBean MemberAccessPolicy standing;
  @MockitoBean AccountDirectory accounts;
  @TestBean(name = "pointsReportTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/points_overview_http", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-points-overview-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/points_overview_http");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  String token(String role, String... permissions) throws Exception {
    var authorities = new ArrayList<String>(List.of("ROLE_" + role));
    authorities.addAll(List.of(permissions));
    when(sessions.authorities(any())).thenReturn(authorities);
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(actor.toString())
        .claim("sid", UUID.randomUUID().toString()).claim("token_use", "access").claim("role", role)
        .jwtID(UUID.randomUUID().toString()).issueTime(Date.from(now)).notBeforeTime(Date.from(now))
        .expirationTime(Date.from(now.plusSeconds(300))).build();
    var jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claims);
    jwt.sign(new RSASSASigner((RSAPrivateKey) KEYS.getPrivate()));
    return jwt.serialize();
  }

  HttpResponse<String> get(String token) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + URL)).timeout(Duration.ofSeconds(20));
    if (token != null) request.header("Authorization", "Bearer " + token);
    return client.send(request.GET().build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  @Test
  void onlyWalletAdministrationReadsIt() throws Exception {
    assertEquals(401, get(null).statusCode());
    assertEquals(403, get(token("PARTNER")).statusCode());
    assertEquals(403, get(token("ADMIN", "member.manage")).statusCode());
    verifyNoInteractions(wallets, points, reservations);
  }

  @Test
  void everyPointIsActiveOrFrozen() throws Exception {
    UUID shop = UUID.randomUUID(), stopped = UUID.randomUUID();
    UUID holder = UUID.randomUUID(), ended = UUID.randomUUID(), blocked = UUID.randomUUID();
    when(wallets.all()).thenReturn(List.of(new WalletBalances.Balance(shop, 1000, 200),
        new WalletBalances.Balance(stopped, 300, 50), new WalletBalances.Balance(UUID.randomUUID(), 0, 0)));
    when(partners.byIds(any())).thenReturn(Map.of(shop, partner(shop, "ACTIVE", "Shop"),
        stopped, partner(stopped, "SUSPENDED", "Stopped shop")));
    when(points.positive()).thenReturn(Map.of(holder, 40L, ended, 30L));
    // The blocked member holds nothing but a reservation waiting to be handed over.
    when(reservations.byMember()).thenReturn(Map.of(holder, 5L, blocked, 7L));
    when(members.currentCardHolders(any())).thenReturn(Set.of(holder));
    when(standing.termActive(ended)).thenReturn(false);
    when(standing.termActive(blocked)).thenReturn(true);
    when(members.memberNumbers(any())).thenReturn(Map.of(holder, "JVX-1"));
    when(accounts.summaries(any())).thenReturn(Map.of(holder, account(holder, "Holder"), ended, account(ended, "Ended"),
        blocked, account(blocked, "Blocked")));

    var response = get(token("ADMIN", "wallet.manage"));

    assertEquals(200, response.statusCode(), response.body());
    verify(sessions).require(eq(actor), any(), eq("wallet.manage"));
    JsonNode body = JsonMapper.builder().build().readTree(response.body());
    assertAmounts(body.path("partners"), 1550, 1000, 550);
    assertAmounts(body.path("members"), 82, 40, 42);
    assertAmounts(body.path("all"), 1632, 1040, 592);
    assertEquals(5, body.path("holders").size());
    assertEquals("Shop", body.path("holders").get(0).path("name").asString());
    var states = new java.util.HashMap<String, String>();
    body.path("holders").forEach(h -> states.put(h.path("name").asString(), h.path("state").asString()));
    assertEquals(Map.of("Shop", "ACTIVE", "Stopped shop", "PARTNER_STOPPED", "Holder", "ACTIVE",
        "Ended", "MEMBERSHIP_ENDED", "Blocked", "MEMBER_STOPPED"), states);
  }

  private static void assertAmounts(JsonNode amounts, long total, long active, long frozen) {
    assertEquals(total, amounts.path("total").asLong());
    assertEquals(active, amounts.path("active").asLong());
    assertEquals(frozen, amounts.path("frozen").asLong());
  }

  private static PartnerRef partner(UUID id, String status, String name) {
    return new PartnerRef(id, status, name, BigDecimal.TEN, PartnerTier.REGULAR, null);
  }

  private static AccountSummary account(UUID id, String name) {
    return new AccountSummary(id, name, null, "ACTIVE", Instant.EPOCH);
  }
}
