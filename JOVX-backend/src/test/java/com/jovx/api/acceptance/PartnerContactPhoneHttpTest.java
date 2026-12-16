package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.partners.model.PartnerModels.Owner;
import com.jovx.api.partners.repository.PartnerRepository;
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

/**
 * The partner's own contact phone (the WhatsApp number, owner decision 2026-12-16) over real HTTP: security filter
 * chain, method security, validation, error mapping and JSON shapes, for the administration route and the partner's
 * own. Without a database: the session service, the partner repository and the transaction manager are stand-ins,
 * so the SQL and the V41 column are covered by PartnerJourneyTest (needs PostgreSQL).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class PartnerContactPhoneHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String OWN = "/api/v1/partner/contact-phone";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean PartnerRepository repository;
  @TestBean(name = "partnerTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID(), partner = UUID.randomUUID();
  final String admin = "/api/v1/admin/partners/" + partner + "/contact-phone";

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/partner_contact_phone_http", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-partner-phone-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/partner_contact_phone_http");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
    r.add("jovx.cache.redis-url", () -> "");
  }

  /** A token whose session carries the role and the given permission authorities. */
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
    return phone == null ? "{\"partnerContactPhone\":null}" : "{\"partnerContactPhone\":\"" + phone + "\"}";
  }

  Owner owner(String phone) {
    return new Owner(partner, UUID.randomUUID(), "ACTIVE", BigDecimal.TEN, null, null, null, phone);
  }

  @BeforeEach
  void owners() {
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner(null)));
    when(repository.activeOwner(eq(actor), anyBoolean())).thenReturn(Optional.of(owner(null)));
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    assertStatus(401, send("PUT", admin, body("+963944123456"), null));
    assertStatus(401, send("GET", OWN, null, null));
    assertStatus(401, send("PUT", OWN, body("+963944123456"), null));
    verifyNoInteractions(repository);
  }

  @Test
  void onlySuperAdminOrAnAdminWithPartnerCreateSetsItForAPartner() throws Exception {
    for (String role : List.of("MEMBER", "FAMILY_MEMBER", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE"))
      assertError(403, "FORBIDDEN", send("PUT", admin, body("+963944123456"), token(role)));
    // An admin with other partner permissions only, and a plain admin, are refused too.
    assertError(403, "FORBIDDEN", send("PUT", admin, body("+963944123456"), token("ADMIN")));
    assertError(403, "FORBIDDEN",
        send("PUT", admin, body("+963944123456"), token("ADMIN", "partner.store.manage", "partner.tier.manage")));
    verify(repository, never()).setContactPhone(any(), any());
  }

  @Test
  void administrationSetsChangesAndClearsAPartnersNumber() throws Exception {
    for (String access : List.of(token("SUPER_ADMIN"), token("ADMIN", "partner.create"))) {
      var saved = send("PUT", admin, body("0944 123 456"), access);
      assertStatus(200, saved);
      assertEquals("{\"partnerContactPhone\":\"+963944123456\"}", saved.body());
    }
    verify(repository, times(2)).setContactPhone(partner, "+963944123456");
    verify(sessions, atLeastOnce()).require(eq(actor), any(), eq("partner.create"));
    verify(repository, times(2)).audit(eq(partner), eq(actor), eq("CONTACT_PHONE_CHANGED"), any());

    // Clearing: null, blank and a missing field all store null.
    when(repository.lockOwner(partner)).thenReturn(Optional.of(owner("+963944123456")));
    String access = token("SUPER_ADMIN");
    for (String cleared : List.of(body(null), body("   "), "{}")) {
      var answer = send("PUT", admin, cleared, access);
      assertStatus(200, answer);
      assertEquals("{\"partnerContactPhone\":null}", answer.body());
    }
    verify(repository, times(3)).setContactPhone(partner, null);
  }

  @Test
  void anInvalidNumberStoresNothingAndIsA400() throws Exception {
    String access = token("SUPER_ADMIN");
    for (String bad : List.of("2025550101", "+963 12", "phone", "0944123", "+963 0944 1234567", "call me"))
      assertError(400, "INVALID_PHONE_NUMBER", send("PUT", admin, body(bad), access));
    assertError(400, "INVALID_REQUEST", send("PUT", admin, body("1".repeat(65)), access));
    assertError(400, "INVALID_REQUEST", send("PUT", admin, "{", access));
    verify(repository, never()).setContactPhone(any(), any());
  }

  @Test
  void anUnknownPartnerIs404() throws Exception {
    when(repository.lockOwner(partner)).thenReturn(Optional.empty());
    assertError(404, "PARTNER_NOT_FOUND", send("PUT", admin, body("+963944123456"), token("SUPER_ADMIN")));
    verify(repository, never()).setContactPhone(any(), any());
  }

  @Test
  void onlyThePartnerOwnerUsesTheOwnRoutes() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "ADMIN_EMPLOYEE", "MEMBER", "FAMILY_MEMBER", "PARTNER_EMPLOYEE")) {
      String access = token(role, "partner.create");
      assertError(403, "FORBIDDEN", send("GET", OWN, null, access));
      assertError(403, "FORBIDDEN", send("PUT", OWN, body("+963944123456"), access));
    }
    verify(repository, never()).setContactPhone(any(), any());
  }

  @Test
  void thePartnerOwnerReadsSetsAndClearsOnlyItsOwnNumber() throws Exception {
    String access = token("PARTNER");
    var none = send("GET", OWN, null, access);
    assertStatus(200, none);
    assertEquals("{\"partnerContactPhone\":null}", none.body());
    verify(sessions, atLeastOnce()).requireRole(eq(actor), any(), eq("PARTNER"));

    var saved = send("PUT", OWN, body("00963 944-123-456"), access);
    assertStatus(200, saved);
    assertEquals("{\"partnerContactPhone\":\"+963944123456\"}", saved.body());
    // The partner is the one the signed-in account owns: the route takes no partner id, so another partner's
    // number cannot be named.
    verify(repository).setContactPhone(partner, "+963944123456");
    verify(repository, never()).setContactPhone(argThat(id -> !partner.equals(id)), any());
    verify(repository).audit(eq(partner), eq(actor), eq("CONTACT_PHONE_CHANGED"), any());

    when(repository.activeOwner(eq(actor), anyBoolean())).thenReturn(Optional.of(owner("+963944123456")));
    assertEquals("{\"partnerContactPhone\":\"+963944123456\"}", send("GET", OWN, null, access).body());
    assertEquals("{\"partnerContactPhone\":null}", send("PUT", OWN, body(""), access).body());
    verify(repository).setContactPhone(partner, null);
  }

  @Test
  void theSameNumberAgainWritesNothingAndAnInvalidOneIsRefused() throws Exception {
    String access = token("PARTNER");
    when(repository.activeOwner(eq(actor), anyBoolean())).thenReturn(Optional.of(owner("+963944123456")));
    assertEquals("{\"partnerContactPhone\":\"+963944123456\"}", send("PUT", OWN, body("0944123456"), access).body());
    verify(repository, never()).setContactPhone(any(), any());
    assertError(400, "INVALID_PHONE_NUMBER", send("PUT", OWN, body("abc"), access));
    verify(repository, never()).setContactPhone(any(), any());
  }

  @Test
  void aPartnerWithoutAnActiveAccountIsForbidden() throws Exception {
    when(repository.activeOwner(eq(actor), anyBoolean())).thenReturn(Optional.empty());
    String access = token("PARTNER");
    assertError(403, "FORBIDDEN", send("GET", OWN, null, access));
    assertError(403, "FORBIDDEN", send("PUT", OWN, body("+963944123456"), access));
    verify(repository, never()).setContactPhone(any(), any());
  }
}
