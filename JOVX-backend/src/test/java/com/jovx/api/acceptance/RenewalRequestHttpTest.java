package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.model.RenewalRequests.*;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.AdminAudience;
import com.jovx.api.membership.repository.RenewalRequestRepository;
import com.jovx.api.security.api.AccountDirectory;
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
 * Renewal requests and their review over real HTTP: security filter chain, JWT decoder, method security, validation,
 * error mapping and JSON shapes. Without a database: the session service, the repository and the transaction
 * manager are stand-ins.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class RenewalRequestHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String QUOTE = "/api/v1/member/renewal";
  static final String CREATE = "/api/v1/member/renewal-requests";
  static final String LIST = "/api/v1/admin/renewal-requests";
  static final List<String> NOT_STAFF = List.of("MEMBER", "FAMILY_MEMBER", "PARTNER", "PARTNER_EMPLOYEE");
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean RenewalRequestRepository requests;
  @MockitoBean MembershipRepository memberships;
  /** Nobody on the staff holds a grant in these tests: no staff notice is raised. */
  @MockitoBean AdminAudience admins;
  @MockitoBean AccountDirectory directory;
  @TestBean(name = "membershipTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/renewal_request_http", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-renewal-request-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/renewal_request_http");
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

  static final Instant EXPIRES = Instant.parse("2027-01-15T10:00:00Z");
  final UUID planId = UUID.randomUUID();

  Member row() {
    return new Member(actor, "JX-1042", planId, Instant.parse("2026-07-15T10:00:00Z"), EXPIRES);
  }

  void memberOnPlan(boolean active) {
    when(memberships.member(actor)).thenReturn(Optional.of(row()));
    when(memberships.plan(planId)).thenReturn(Optional.of(new Plan(planId, "سنوية", 190000, "SYP", 6, 2, active)));
  }

  String create(UUID key) {
    return "{\"clientKey\":\"" + key + "\",\"expectedExpiresAt\":\"2027-01-15T10:00:00Z\",\"expectedPriceAmount\":190000}";
  }

  String approval(UUID id) {
    return LIST + "/" + id + "/approval";
  }

  String rejection(UUID id) {
    return LIST + "/" + id + "/rejection";
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    var id = UUID.randomUUID();
    assertStatus(401, send("GET", QUOTE, null, null));
    assertStatus(401, send("POST", CREATE, create(UUID.randomUUID()), null));
    assertStatus(401, send("GET", LIST, null, null));
    assertStatus(401, send("POST", approval(id), "{\"payment\":{\"method\":\"CASH\"}}", null));
    assertStatus(401, send("POST", rejection(id), "{\"note\":\"سبب الرفض\"}", null));
    verifyNoInteractions(requests);
  }

  @Test
  void onlyTheCardHolderAsks() throws Exception {
    for (String role : List.of("FAMILY_MEMBER", "SUPER_ADMIN", "ADMIN", "PARTNER")) {
      String access = token(role);
      assertError(403, "FORBIDDEN", send("GET", QUOTE, null, access));
      assertError(403, "FORBIDDEN", send("POST", CREATE, create(UUID.randomUUID()), access));
    }
    verifyNoInteractions(requests);
  }

  @Test
  void onlyStaffReview() throws Exception {
    var id = UUID.randomUUID();
    for (String role : NOT_STAFF) {
      String access = token(role);
      assertError(403, "FORBIDDEN", send("GET", LIST, null, access));
      assertError(403, "FORBIDDEN", send("POST", approval(id), "{\"payment\":{\"method\":\"CASH\"}}", access));
      assertError(403, "FORBIDDEN", send("POST", rejection(id), "{\"note\":\"سبب الرفض\"}", access));
    }
    verifyNoInteractions(requests);
  }

  @Test
  void theQuoteHasItsShapeWithAnExplicitNullRequest() throws Exception {
    memberOnPlan(true);
    var response = send("GET", QUOTE, null, token("MEMBER"));
    assertStatus(200, response);
    assertEquals("{\"planName\":\"سنوية\",\"priceAmount\":190000,\"currency\":\"SYP\",\"durationMonths\":6,"
        + "\"expiresAt\":\"2027-01-15T10:00:00Z\",\"previewExpiresAt\":\"2027-07-15T10:00:00Z\",\"canRequest\":true,"
        + "\"request\":null}", response.body());
  }

  @Test
  void aRequestIsRecordedAndAChangedQuoteIsRefused() throws Exception {
    memberOnPlan(true);
    when(memberships.memberForUpdate(actor)).thenReturn(Optional.of(row()));
    String access = token("MEMBER");
    var created = send("POST", CREATE, create(UUID.randomUUID()), access);
    assertStatus(200, created);
    assertTrue(created.body().contains("\"status\":\"PENDING\""), created.body());
    verify(requests).insert(any());

    assertError(409, "RENEWAL_QUOTE_CHANGED", send("POST", CREATE,
        create(UUID.randomUUID()).replace("190000", "150000"), access));
    for (String bad : List.of("{}", "{\"clientKey\":\"nope\"}", create(UUID.randomUUID()).replace("190000", "-1")))
      assertError(400, "INVALID_REQUEST", send("POST", CREATE, bad, access));
    verify(requests, times(1)).insert(any());
  }

  @Test
  void badReviewInputStoresNothing() throws Exception {
    String access = token("SUPER_ADMIN");
    var id = UUID.randomUUID();
    assertError(400, "INVALID_REQUEST", send("GET", LIST + "?status=WAITING", null, access));
    assertError(400, "INVALID_REQUEST", send("GET", LIST + "?limit=101", null, access));
    assertError(400, "INVALID_REQUEST", send("POST", approval(id), "{\"payment\":{}}", access));
    assertError(400, "INVALID_REQUEST", send("POST", approval(id), "{\"payment\":{\"method\":\"CHEQUE\"}}", access));
    assertError(400, "INVALID_REQUEST", send("POST", rejection(id), "{\"note\":\" \"}", access));
    assertError(404, "RENEWAL_REQUEST_NOT_FOUND", send("POST", rejection(id), "{\"note\":\"سبب الرفض\"}", access));
    verify(requests, never()).approve(any(), any(), any(), any(), any());
    verify(requests, never()).reject(any(), any(), any(), any());
  }

  @Test
  void staffListPendingRequestsWithTheMember() throws Exception {
    memberOnPlan(true);
    var pending = new RenewalRequest(UUID.randomUUID(), UUID.randomUUID(), actor, planId, 190000, "SYP", 6, EXPIRES,
        RenewalStatus.PENDING, Instant.parse("2026-12-13T09:00:00Z"), null, null, null, null);
    when(requests.list(RenewalStatus.PENDING, "JX-1042", 0, 31)).thenReturn(List.of(pending));
    when(memberships.members(any())).thenReturn(List.of(row()));
    when(directory.summaries(any())).thenReturn(Map.of(actor,
        new AccountDirectory.AccountSummary(actor, "سارة", "+963944000111", "ACTIVE", Instant.now())));
    var response = send("GET", LIST + "?memberNumber=JX-1042", null, token("SUPER_ADMIN"));
    assertStatus(200, response);
    assertTrue(response.body().startsWith("{\"items\":[{\"id\":\"" + pending.id() + "\",\"status\":\"PENDING\","
        + "\"memberId\":\"" + actor + "\",\"memberNumber\":\"JX-1042\",\"memberName\":\"سارة\""), response.body());
    assertTrue(response.body().endsWith("\"reviewedAt\":null,\"reviewedByName\":null,\"reviewNote\":null,"
        + "\"newExpiresAt\":null,\"paymentMethod\":null,\"paidAmount\":null}],\"hasMore\":false}"), response.body());
  }
}
