package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.repository.RenewalContactRepository;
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
 * The renewal WhatsApp number over real HTTP: security filter chain, JWT decoder, method security, validation,
 * error mapping and JSON shapes. Without a database: the session service, the repository and the transaction
 * manager are stand-ins.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class RenewalContactHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String ADMIN = "/api/v1/admin/settings/renewal-contact";
  static final String MEMBER = "/api/v1/member/renewal-contact";
  static final String PUBLIC = "/api/v1/public/card-contact";
  static final List<String> NOT_SUPER_ADMIN =
      List.of("ADMIN", "ADMIN_EMPLOYEE", "MEMBER", "FAMILY_MEMBER", "PARTNER", "PARTNER_EMPLOYEE");
  static final List<String> NOT_MEMBER =
      List.of("SUPER_ADMIN", "ADMIN", "ADMIN_EMPLOYEE", "FAMILY_MEMBER", "PARTNER", "PARTNER_EMPLOYEE");
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean RenewalContactRepository repository;
  @TestBean(name = "membershipTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/renewal_contact_http", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-renewal-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/renewal_contact_http");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  String token(String role) throws Exception {
    when(sessions.authorities(any())).thenReturn(List.of("ROLE_" + role));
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

  @Test
  void everyRouteNeedsASession() throws Exception {
    assertStatus(401, send("GET", ADMIN, null, null));
    assertStatus(401, send("PUT", ADMIN, body("+963944123456"), null));
    assertStatus(401, send("GET", MEMBER, null, null));
    verifyNoInteractions(repository);
  }

  @Test
  void onlySuperAdminReadsAndSetsTheNumber() throws Exception {
    for (String role : NOT_SUPER_ADMIN) {
      String access = token(role);
      assertError(403, "FORBIDDEN", send("GET", ADMIN, null, access));
      assertError(403, "FORBIDDEN", send("PUT", ADMIN, body("+963944123456"), access));
    }
    verifyNoInteractions(repository);
  }

  @Test
  void onlyTheCardHolderReadsIt() throws Exception {
    for (String role : NOT_MEMBER) assertError(403, "FORBIDDEN", send("GET", MEMBER, null, token(role)));
    verifyNoInteractions(repository);
  }

  @Test
  void superAdminSetsReadsAndClearsTheNumber() throws Exception {
    String access = token("SUPER_ADMIN");
    when(repository.whatsappPhone()).thenReturn(Optional.empty());
    var empty = send("GET", ADMIN, null, access);
    assertStatus(200, empty);
    assertEquals("{\"whatsappPhone\":null}", empty.body());

    var saved = send("PUT", ADMIN, body("00963 944-123-456"), access);
    assertStatus(200, saved);
    assertEquals("{\"whatsappPhone\":\"+963944123456\"}", saved.body());
    verify(repository).saveWhatsappPhone(eq("+963944123456"), eq(actor), any());
    verify(sessions, atLeastOnce()).requireRole(eq(actor), any(), eq("SUPER_ADMIN"));
    // Owner decision 2026-12-14: typed without a country code it is a Syrian number.
    for (String local : List.of("0944123456", "944 123 456", "963944123456")) {
      var again = send("PUT", ADMIN, body(local), access);
      assertStatus(200, again);
      assertEquals("{\"whatsappPhone\":\"+963944123456\"}", again.body());
    }

    when(repository.whatsappPhone()).thenReturn(Optional.of("+963944123456"));
    assertEquals("{\"whatsappPhone\":\"+963944123456\"}", send("GET", ADMIN, null, access).body());

    for (String cleared : List.of(body(null), body("  "), "{}")) {
      var answer = send("PUT", ADMIN, cleared, access);
      assertStatus(200, answer);
      assertEquals("{\"whatsappPhone\":null}", answer.body());
    }
    verify(repository, times(3)).saveWhatsappPhone(isNull(), eq(actor), any());
  }

  @Test
  void anInvalidNumberStoresNothing() throws Exception {
    String access = token("SUPER_ADMIN");
    for (String bad : List.of("2025550101", "+963 12", "phone", "0944123", "+963 0944 1234567"))
      assertError(400, "INVALID_PHONE_NUMBER", send("PUT", ADMIN, body(bad), access));
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN, body("1".repeat(65)), access));
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN, "{", access));
    verify(repository, never()).saveWhatsappPhone(any(), any(), any());
  }

  @Test
  void theMemberReadsTheNumberOrNull() throws Exception {
    String access = token("MEMBER");
    when(repository.whatsappPhone()).thenReturn(Optional.empty());
    var none = send("GET", MEMBER, null, access);
    assertStatus(200, none);
    assertEquals("{\"whatsappPhone\":null}", none.body());

    when(repository.whatsappPhone()).thenReturn(Optional.of("+963944123456"));
    var set = send("GET", MEMBER, null, access);
    assertStatus(200, set);
    assertEquals("{\"whatsappPhone\":\"+963944123456\"}", set.body());
    verify(sessions, times(2)).requireRole(eq(actor), any(), eq("MEMBER"));
  }

  /** Owner decision 2026-12-19: a visitor and a family member ask the staff how to get a card. */
  @Test
  void anyoneReadsTheCardContactWithoutASession() throws Exception {
    when(repository.whatsappPhone()).thenReturn(Optional.empty());
    var none = send("GET", PUBLIC, null, null);
    assertStatus(200, none);
    assertEquals("{\"whatsappPhone\":null}", none.body());

    when(repository.whatsappPhone()).thenReturn(Optional.of("+963944123456"));
    var visitor = send("GET", PUBLIC, null, null);
    assertStatus(200, visitor);
    assertEquals("{\"whatsappPhone\":\"+963944123456\"}", visitor.body());
    var family = send("GET", PUBLIC, null, token("FAMILY_MEMBER"));
    assertStatus(200, family);
    assertEquals("{\"whatsappPhone\":\"+963944123456\"}", family.body());
    verify(sessions, never()).requireRole(any(), any(), any());
  }

  @Test
  void theCardContactIsReadOnly() throws Exception {
    for (String method : List.of("PUT", "POST", "DELETE"))
      assertStatus(401, send(method, PUBLIC, body("+963944123456"), null));
    verify(repository, never()).saveWhatsappPhone(any(), any(), any());
  }
}
