package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.legal.model.LegalModels.DocumentVersion;
import com.jovx.api.legal.model.LegalModels.LegalKey;
import com.jovx.api.legal.repository.LegalRepository;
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
 * The legal document routes over real HTTP: security filter chain, JWT decoder, method security, bean
 * validation and error mapping. Without a database: the session lookup, the legal repository and the
 * transaction manager are stand-ins; PartnerJourneyTest covers the real ones.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class LegalDocumentHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String PUBLIC = "/api/v1/public/legal-documents/";
  static final String ADMIN = "/api/v1/admin/legal-documents";
  static final String BODY = "{\"locale\":\"ar\",\"title\":\"T\",\"body\":\"B\",\"expectedVersion\":1}";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean LegalRepository repository;
  @TestBean(name = "legalTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final DocumentVersion seeded = new DocumentVersion(
      LegalKey.TERMS, "ar", 1, "الشروط والأحكام", "فقرة.\n\nأخرى.", Instant.parse("2026-08-24T00:00:00Z"), null);

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/legal_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-legal-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/legal_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  @BeforeEach
  void aSeededDocument() {
    when(repository.current(LegalKey.TERMS, "ar", "ar")).thenReturn(Optional.of(seeded));
    when(repository.current(LegalKey.TERMS, "en", "ar")).thenReturn(Optional.of(seeded));
    when(repository.latest(LegalKey.TERMS, "ar")).thenReturn(Optional.of(seeded));
    when(repository.currentVersions()).thenReturn(List.of(seeded));
    when(repository.history(LegalKey.TERMS, "ar", Integer.MAX_VALUE, 20)).thenReturn(List.of(seeded));
  }

  String token(String role, String... permissions) throws Exception {
    var authorities = new ArrayList<>(List.of("ROLE_" + role));
    authorities.addAll(List.of(permissions));
    when(sessions.authorities(any())).thenReturn(List.copyOf(authorities));
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(actor.toString())
        .claim("sid", UUID.randomUUID().toString()).claim("token_use", "access").claim("role", role)
        .jwtID(UUID.randomUUID().toString()).issueTime(Date.from(now)).notBeforeTime(Date.from(now))
        .expirationTime(Date.from(now.plusSeconds(300))).build();
    var jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claims);
    jwt.sign(new RSASSASigner((RSAPrivateKey) KEYS.getPrivate()));
    return jwt.serialize();
  }

  HttpResponse<String> send(String method, String path, String body, String token) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path))
        .timeout(Duration.ofSeconds(20));
    if (token != null) request.header("Authorization", "Bearer " + token);
    if (body != null) request.header("Content-Type", "application/json");
    request.method(method, body == null
        ? HttpRequest.BodyPublishers.noBody()
        : HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8));
    return client.send(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  HttpResponse<String> get(String path, String token) throws Exception {
    return send("GET", path, null, token);
  }

  HttpResponse<String> put(String key, String body, String token) throws Exception {
    return send("PUT", ADMIN + "/" + key, body, token);
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  @Test
  void anyoneReadsADocumentAsUtf8TextInTheServedLocale() throws Exception {
    String expected = "{\"key\":\"terms\",\"locale\":\"ar\",\"title\":\"الشروط والأحكام\","
        + "\"body\":\"فقرة.\\n\\nأخرى.\",\"version\":1,\"updatedAt\":\"2026-08-24T00:00:00Z\"}";
    for (String query : List.of("", "?locale=ar", "?locale=en", "?locale=fr")) {
      var response = get(PUBLIC + "terms" + query, null);
      assertEquals(200, response.statusCode(), response.body());
      assertEquals(expected, response.body(), query);
    }
    assertError(404, "LEGAL_DOCUMENT_NOT_FOUND", get(PUBLIC + "cookies", null));
  }

  @Test
  void onlyReadingOneDocumentIsPublic() throws Exception {
    assertEquals(401, send("PUT", PUBLIC + "terms", BODY, null).statusCode());
    assertEquals(401, send("POST", PUBLIC + "terms", BODY, null).statusCode());
    assertEquals(401, send("DELETE", PUBLIC + "terms", null, null).statusCode());
    assertEquals(401, get("/api/v1/public/legal-documents", null).statusCode());
    assertEquals(401, get(PUBLIC + "terms/versions", null).statusCode());
    verifyNoInteractions(repository);
  }

  @Test
  void administrationRoutesNeedTheLegalPermission() throws Exception {
    assertEquals(401, get(ADMIN, null).statusCode());
    assertEquals(401, get(ADMIN + "/terms/versions", null).statusCode());
    assertEquals(401, put("terms", BODY, null).statusCode());
    for (String role : List.of("MEMBER", "PARTNER", "ADMIN", "ADMIN_EMPLOYEE")) {
      String access = token(role, "partner.create");
      assertEquals(403, get(ADMIN, access).statusCode(), role);
      assertEquals(403, get(ADMIN + "/terms/versions", access).statusCode(), role);
      assertEquals(403, put("terms", BODY, access).statusCode(), role);
    }
    verifyNoInteractions(repository);
  }

  @Test
  void aSuperAdminOrAGrantedAdminReadsAndPublishes() throws Exception {
    for (String access : List.of(token("SUPER_ADMIN"), token("ADMIN", "legal.manage"))) {
      clearInvocations(sessions, repository);
      var list = get(ADMIN, access);
      assertEquals(200, list.statusCode(), list.body());
      assertTrue(list.body().startsWith("[{\"key\":\"terms\",\"locale\":\"ar\""), list.body());
      assertTrue(list.body().contains("\"publishedBy\":null"), list.body());
      assertEquals(list.body(), get(ADMIN + "/terms/versions", access).body());
      var published = put("terms", BODY, access);
      assertEquals(200, published.statusCode(), published.body());
      assertTrue(published.body().contains("\"version\":2"), published.body());
      assertTrue(published.body().contains("\"publishedBy\":\"" + actor + "\""), published.body());
      verify(repository).insert(any());
      // The service re-checks the stored account and session inside its transaction.
      verify(sessions, times(3)).require(eq(actor), any(), eq("legal.manage"));
    }
  }

  @Test
  void refusedPublicationsAnswerTheUniformError() throws Exception {
    String access = token("SUPER_ADMIN");
    assertError(409, "LEGAL_DOCUMENT_VERSION_CONFLICT",
        put("terms", BODY.replace(":1}", ":0}"), access));
    assertError(404, "LEGAL_DOCUMENT_NOT_FOUND", put("cookies", BODY, access));
    assertError(400, "UNSUPPORTED_LOCALE", put("terms", BODY.replace("\"ar\"", "\"fr\""), access));
    assertError(400, "LEGAL_TITLE_INVALID", put("terms", BODY.replace("\"T\"", "\"a\\nb\""), access));
    assertError(400, "LEGAL_BODY_INVALID", put("terms", BODY.replace("\"B\"", "\"a\\u0000\""), access));
    for (String invalid : List.of(
        "{\"locale\":\"ar\",\"title\":\"T\",\"body\":\"B\"}",
        BODY.replace(":1}", ":-1}"),
        BODY.replace("\"T\"", "\" \""),
        BODY.replace("\"B\"", "\"\""),
        BODY.replace("\"T\"", "\"" + "x".repeat(201) + "\""),
        BODY.replace("\"B\"", "\"" + "x".repeat(100_001) + "\""),
        "not json"))
      assertError(400, "INVALID_REQUEST", put("terms", invalid, access));
    assertError(400, "LEGAL_BODY_INVALID",
        put("terms", BODY.replace("\"B\"", "\"" + "x".repeat(50_001) + "\""), access));
    verify(repository, never()).insert(any());
  }

  /** 50000 characters once the line endings are line feeds, although longer as sent. */
  @Test
  void theBodyLimitAppliesAfterLineEndingsAreNormalised() throws Exception {
    String body = "x\\r\\n".repeat(24_999) + "xx";
    var published = put("terms", BODY.replace("\"B\"", "\"" + body + "\""), token("SUPER_ADMIN"));
    assertEquals(200, published.statusCode(), published.body());
    var stored = org.mockito.ArgumentCaptor.forClass(DocumentVersion.class);
    verify(repository).insert(stored.capture());
    assertEquals(50_000, stored.getValue().body().length());
  }
}
