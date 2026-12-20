package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

import com.jovx.api.partners.repository.PartnerLookupRepository;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.wallets.model.WalletModels.*;
import com.jovx.api.wallets.repository.WalletRepository;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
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

/**
 * The wallet top-up WhatsApp number (owner decision 2026-12-20) over real HTTP: security filter chain, JWT decoder, method security, validation,
 * error mapping and JSON shapes. Without a database: the session service, the repositories and the transaction
 * manager are stand-ins; the SQL and V43 are covered by the PostgreSQL-gated tests.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class WalletTopupContactHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String ADMIN = "/api/v1/admin/wallets/topup-contact";
  static final String WALLET = "/api/v1/partner/wallet";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean WalletRepository repository;
  @MockitoBean PartnerLookupRepository partners;
  @TestBean(name = "walletTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/wallet_topup_contact_http", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-wallet-contact-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/wallet_topup_contact_http");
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

  HttpResponse<String> send(String method, String target, String body, String token) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + target))
        .timeout(Duration.ofSeconds(20));
    if (token != null) request.header("Authorization", "Bearer " + token);
    if (body != null) request.header("Content-Type", "application/json");
    request.method(method, body == null
        ? HttpRequest.BodyPublishers.noBody()
        : HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8));
    return client.send(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static void assertStatus(int status, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.uri() + " " + response.body());
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertStatus(status, response);
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  static String body(String phone) {
    return phone == null ? "{\"whatsappPhone\":null}" : "{\"whatsappPhone\":\"" + phone + "\"}";
  }

  final UUID partnerId = UUID.randomUUID();

  void ownWallet(String phone) {
    when(partners.ownedBy(eq(actor), any())).thenReturn(Optional.of(new PartnerRef(partnerId, "ACTIVE", "Shop", java.math.BigDecimal.TEN, null, null)));
    when(repository.settings()).thenReturn(new Settings(1000, 1_000_000, 500));
    when(repository.wallet(partnerId)).thenReturn(new Wallet(partnerId, 10, 0));
    when(repository.ledger(any(), anyInt())).thenReturn(List.of());
    when(repository.requests(any(), any(), anyInt())).thenReturn(List.of());
    when(repository.topupWhatsappPhone()).thenReturn(Optional.ofNullable(phone));
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    assertStatus(401, send("GET", ADMIN, null, null));
    assertStatus(401, send("PUT", ADMIN, body("+963944123456"), null));
    verifyNoInteractions(repository);
  }

  @Test
  void onlyWalletManageReadsAndSetsTheNumber() throws Exception {
    for (String role : List.of("ADMIN", "ADMIN_EMPLOYEE", "MEMBER", "FAMILY_MEMBER", "PARTNER", "PARTNER_EMPLOYEE")) {
      String access = token(role, "wallet.read");
      assertError(403, "FORBIDDEN", send("GET", ADMIN, null, access));
      assertError(403, "FORBIDDEN", send("PUT", ADMIN, body("+963944123456"), access));
    }
    verify(repository, never()).saveTopupWhatsappPhone(any(), any(), any());
  }

  @Test
  void administrationSetsReadsAndClearsTheNumber() throws Exception {
    for (String access : List.of(token("SUPER_ADMIN"), token("ADMIN", "wallet.manage"))) {
      when(repository.topupWhatsappPhone()).thenReturn(Optional.empty());
      var empty = send("GET", ADMIN, null, access);
      assertStatus(200, empty);
      assertEquals("{\"whatsappPhone\":null}", empty.body());
      var saved = send("PUT", ADMIN, body("00963 944-123-456"), access);
      assertStatus(200, saved);
      assertEquals("{\"whatsappPhone\":\"+963944123456\"}", saved.body());
    }
    verify(repository, times(2)).saveTopupWhatsappPhone(eq("+963944123456"), eq(actor), any());
    verify(sessions, atLeastOnce()).require(eq(actor), any(), eq("wallet.manage"));
    // Typed without a country code it is a Syrian number.
    String access = token("SUPER_ADMIN");
    assertEquals("{\"whatsappPhone\":\"+963944123456\"}", send("PUT", ADMIN, body("0944123456"), access).body());

    when(repository.topupWhatsappPhone()).thenReturn(Optional.of("+963944123456"));
    assertEquals("{\"whatsappPhone\":\"+963944123456\"}", send("GET", ADMIN, null, access).body());

    for (String cleared : List.of(body(null), body("  "), "{}")) {
      var answer = send("PUT", ADMIN, cleared, access);
      assertStatus(200, answer);
      assertEquals("{\"whatsappPhone\":null}", answer.body());
    }
    verify(repository, times(3)).saveTopupWhatsappPhone(isNull(), eq(actor), any());
  }

  @Test
  void anInvalidNumberStoresNothing() throws Exception {
    String access = token("SUPER_ADMIN");
    for (String bad : List.of("2025550101", "+963 12", "phone", "0944123", "+963 0944 1234567"))
      assertError(400, "INVALID_PHONE_NUMBER", send("PUT", ADMIN, body(bad), access));
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN, body("1".repeat(65)), access));
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN, "{", access));
    verify(repository, never()).saveTopupWhatsappPhone(any(), any(), any());
  }

  @Test
  void thePartnerWalletCarriesTheNumberOrNull() throws Exception {
    String access = token("PARTNER");
    ownWallet(null);
    var none = send("GET", WALLET, null, access);
    assertStatus(200, none);
    assertTrue(none.body().contains("\"topupWhatsappPhone\":null"), none.body());

    ownWallet("+963944123456");
    var set = send("GET", WALLET, null, access);
    assertStatus(200, set);
    assertTrue(set.body().contains("\"topupWhatsappPhone\":\"+963944123456\""), set.body());
  }

  @Test
  void theWalletRouteStillRefusesOthers() throws Exception {
    for (String role : List.of("MEMBER", "FAMILY_MEMBER"))
      assertError(403, "FORBIDDEN", send("GET", WALLET, null, token(role)));
  }
}
