package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.accountdeletion.model.AccountDeletionModels.*;
import com.jovx.api.accountdeletion.repository.AccountDeletionRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.AdminAudience;
import com.jovx.api.security.internal.sessions.AuthFailure;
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
 * The account deletion routes over real HTTP: security filter chain, JWT decoder, method security, bean
 * validation, error mapping and JSON shapes. Without a database: the session service, the repositories
 * and the transaction manager are stand-ins; PartnerJourneyTest covers the real ones.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class AccountDeletionHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String MEMBER = "/api/v1/member/account-deletion";
  static final String CANCEL = MEMBER + "/cancellation";
  static final String ADMIN = "/api/v1/admin/account-deletions";
  static final String PIN = "{\"currentPin\":\"048291\"}";
  static final String REASON = "{\"errorCode\":\"IDENTITY_NOT_CONFIRMED\"}";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AccountDeletionRepository repository;
  @MockitoBean MembershipRepository memberships;
  /** Nobody on the staff holds a grant in these tests: no staff notice is raised. */
  @MockitoBean AdminAudience admins;
  @TestBean(name = "accountDeletionTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final DeletionRequest pending = new DeletionRequest(UUID.randomUUID(), "DEL-000001", actor, Status.PENDING, Source.APP,
      Instant.parse("2026-11-25T09:00:00Z"), Instant.parse("2026-11-25T09:00:00Z"), null, null, null);

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/deletion_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-deletion-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/deletion_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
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

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  List<HttpResponse<String>> memberCalls(String token) throws Exception {
    return List.of(send("GET", MEMBER, null, token), send("POST", MEMBER, PIN, token), send("POST", CANCEL, null, token));
  }

  List<HttpResponse<String>> adminCalls(String token) throws Exception {
    String one = ADMIN + "/" + pending.id();
    return List.of(send("GET", ADMIN, null, token), send("POST", one + "/processing", null, token),
        send("POST", one + "/completion", null, token), send("POST", one + "/failure", REASON, token));
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    for (var response : memberCalls(null)) assertEquals(401, response.statusCode(), response.uri().toString());
    for (var response : adminCalls(null)) assertEquals(401, response.statusCode(), response.uri().toString());
    verifyNoInteractions(repository, memberships);
  }

  @Test
  void onlyAMemberUsesTheMemberRoutes() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE")) {
      for (var response : memberCalls(token(role, "account.deletion.manage")))
        assertEquals(403, response.statusCode(), role + " " + response.uri());
    }
    verify(sessions, never()).verifyOwnPin(any(), any(), any());
    verifyNoInteractions(repository);
  }

  @Test
  void administrationRoutesNeedTheDeletionPermission() throws Exception {
    for (String role : List.of("MEMBER", "PARTNER", "ADMIN", "ADMIN_EMPLOYEE")) {
      for (var response : adminCalls(token(role, "member.manage", "legal.manage")))
        assertEquals(403, response.statusCode(), role + " " + response.uri());
    }
    verifyNoInteractions(repository, memberships);
  }

  @Test
  void theMemberReadsRequestsAndCancels() throws Exception {
    String access = token("MEMBER");
    var none = send("GET", MEMBER, null, access);
    assertEquals(200, none.statusCode(), none.body());
    assertEquals("{\"request\":null}", none.body());

    when(repository.nextRefNumber()).thenReturn(1L);
    var created = send("POST", MEMBER, PIN, access);
    assertEquals(200, created.statusCode(), created.body());
    for (String field : List.of("\"requestRef\":\"DEL-000001\"", "\"status\":\"PENDING\"", "\"source\":\"APP\"",
        "\"completedAt\":null", "\"errorCode\":null", "\"requestedAt\":\"", "\"updatedAt\":\"", "\"id\":\""))
      assertTrue(created.body().contains(field), field + " in " + created.body());
    assertFalse(created.body().contains("048291"));
    verify(sessions).verifyOwnPin(eq(actor), any(), eq("048291"));
    verify(sessions, times(2)).requireRole(eq(actor), any(), eq("MEMBER"));

    when(repository.latest(actor)).thenReturn(Optional.of(pending));
    assertTrue(send("GET", MEMBER, null, access).body().startsWith("{\"request\":{\"id\":\"" + pending.id()));
    when(repository.lockLatest(actor)).thenReturn(Optional.of(pending));
    var cancelled = send("POST", CANCEL, null, access);
    assertEquals(200, cancelled.statusCode(), cancelled.body());
    assertTrue(cancelled.body().contains("\"status\":\"CANCELLED\""));
    assertEquals("no-store", cancelled.headers().firstValue("Cache-Control").orElse(""));
  }

  @Test
  void aMalformedPinOrSourceIsRefusedBeforeItIsChecked() throws Exception {
    String access = token("MEMBER");
    for (String invalid : List.of("{}", "{\"currentPin\":null}", "{\"currentPin\":\"12345\"}",
        "{\"currentPin\":\"abcdef\"}", "{\"currentPin\":\"048291\",\"source\":\"app\"}",
        "{\"currentPin\":\"048291\",\"source\":\"Ahmad\"}", "not json"))
      assertError(400, "INVALID_REQUEST", send("POST", MEMBER, invalid, access));
    verify(sessions, never()).verifyOwnPin(any(), any(), any());
    verifyNoInteractions(repository);
  }

  @Test
  void aWrongPinAndALockoutAnswerTheLoginErrors() throws Exception {
    String access = token("MEMBER");
    doThrow(new AuthFailure(400, "CURRENT_PIN_INCORRECT")).when(sessions).verifyOwnPin(eq(actor), any(), any());
    assertError(400, "CURRENT_PIN_INCORRECT", send("POST", MEMBER, PIN, access));
    doThrow(new AuthFailure(423, "ACCOUNT_LOCKED", 900)).when(sessions).verifyOwnPin(eq(actor), any(), any());
    var locked = send("POST", MEMBER, PIN, access);
    assertError(423, "ACCOUNT_LOCKED", locked);
    assertEquals("900", locked.headers().firstValue("Retry-After").orElse(""));
    verifyNoInteractions(repository);
  }

  @Test
  void aSuperAdminOrAGrantedAdminProcessesRequests() throws Exception {
    when(repository.list(null, 50, 0)).thenReturn(List.of(pending));
    when(repository.lock(pending.id())).thenReturn(Optional.of(pending));
    for (String access : List.of(token("SUPER_ADMIN"), token("ADMIN", "account.deletion.manage"))) {
      clearInvocations(sessions);
      var list = send("GET", ADMIN, null, access);
      assertEquals(200, list.statusCode(), list.body());
      assertTrue(list.body().startsWith("[{\"id\":\"" + pending.id()), list.body());
      // No membership row is stubbed, which is how a deleted account reads: every member field is null.
      for (String field : List.of("memberId", "memberNumber", "memberName", "memberPhone"))
        assertTrue(list.body().contains("\"" + field + "\":null"), list.body());
      var processing = send("POST", ADMIN + "/" + pending.id() + "/processing", null, access);
      assertEquals(200, processing.statusCode(), processing.body());
      assertTrue(processing.body().contains("\"status\":\"PROCESSING\""));
      var failed = send("POST", ADMIN + "/" + pending.id() + "/failure", REASON, access);
      assertEquals(200, failed.statusCode(), failed.body());
      assertTrue(failed.body().contains("\"errorCode\":\"IDENTITY_NOT_CONFIRMED\""));
      // The service re-checks the stored account and session inside its transaction.
      verify(sessions, times(3)).require(eq(actor), any(), eq("account.deletion.manage"));
    }
  }

  @Test
  void refusedAdministrationAnswersTheUniformError() throws Exception {
    String access = token("SUPER_ADMIN");
    String one = ADMIN + "/" + pending.id();
    for (String action : List.of("/processing", "/completion"))
      assertError(404, "DELETION_REQUEST_NOT_FOUND", send("POST", one + action, null, access));
    when(repository.find(pending.id())).thenReturn(Optional.of(pending));
    when(repository.lock(pending.id())).thenReturn(Optional.of(pending.cancelled(pending.requestedAt())));
    assertError(409, "DELETION_REQUEST_CLOSED", send("POST", one + "/processing", null, access));
    assertError(409, "DELETION_REQUEST_CLOSED", send("POST", one + "/failure", REASON, access));
    for (String invalid : List.of("{}", "{\"errorCode\":\"free text\"}", "{\"errorCode\":\"" + "A".repeat(65) + "\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", one + "/failure", invalid, access));
    assertError(400, "INVALID_REQUEST", send("GET", ADMIN + "?status=open", null, access));
    verify(repository, never()).list(any(), anyInt(), anyInt());
    verify(repository, never()).update(any());
  }
}
