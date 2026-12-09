package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.model.NotificationModels.Audience;
import com.jovx.api.notifications.model.NotificationModels.EventSetting;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.service.PartnerLookupService;
import com.jovx.api.ratings.model.RatingModels.*;
import com.jovx.api.ratings.repository.RatingRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AccountDirectory.AccountSummary;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.security.api.MemberAccountErasure;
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
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * The partner rating routes over real HTTP: security filter chain, JWT decoder, method security, bean validation,
 * error mapping and JSON shapes. Without a database: the session service, the repositories and the transaction
 * manager are stand-ins; PartnerJourneyTest covers the SQL against PostgreSQL.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class PartnerRatingHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final Instant AT = Instant.parse("2026-12-04T09:00:00Z");
  static final JsonMapper JSON = JsonMapper.builder().build();
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  /** The shared limiter needs its table; here it only answers whether a place is free. */
  @MockitoBean com.jovx.api.security.internal.sessions.AttemptLimiter limiter;
  @MockitoBean RatingRepository repository;
  @MockitoBean PartnerLookupService partners;
  @MockitoBean NotificationRepository notifications;
  @MockitoBean AccountDirectory directory;
  @MockitoBean(extraInterfaces = MemberAccountErasure.class) ErasedAccounts erased;
  @TestBean(name = "ratingTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final UUID partner = UUID.randomUUID();
  final UUID owner = UUID.randomUUID();
  final UUID reason = UUID.randomUUID();
  final Reason badService = new Reason(reason, "سوء الخدمة", true, 10, AT, AT);
  final Rating stored = new Rating(UUID.randomUUID(), partner, actor, 2, reason, Status.VISIBLE, null, null, null, AT,
      AT);
  final String publicRatings = "/api/v1/public/partners/" + partner + "/ratings";
  final String mine = "/api/v1/member/partners/" + partner + "/rating";
  final String admin = "/api/v1/admin/partner-ratings";
  final String reasons = "/api/v1/admin/rating-reasons";

  /** A transaction manager that only says a transaction is active, which the notifier insists on. */
  static TransactionTemplate noDatabaseTransactions() {
    var manager = mock(PlatformTransactionManager.class);
    when(manager.getTransaction(any())).thenAnswer(call -> {
      TransactionSynchronizationManager.setActualTransactionActive(true);
      return null;
    });
    doAnswer(call -> end()).when(manager).commit(any());
    doAnswer(call -> end()).when(manager).rollback(any());
    return new TransactionTemplate(manager);
  }

  private static Object end() {
    TransactionSynchronizationManager.setActualTransactionActive(false);
    return null;
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/rating_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-ratings-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/rating_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  @BeforeEach
  void anActivePartnerWithOneRating() {
    when(partners.byId(partner)).thenReturn(Optional.of(
        new PartnerRef(partner, "ACTIVE", "مطعم أحمد", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(partners.ownerAccount(partner)).thenReturn(Optional.of(owner));
    when(partners.byIds(any())).thenReturn(Map.of(partner,
        new PartnerRef(partner, "ACTIVE", "مطعم أحمد", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    when(repository.insert(any())).thenReturn(true);
    when(repository.reasonForShare(reason)).thenReturn(Optional.of(badService));
    when(repository.summary(partner)).thenReturn(new Summary(Map.of(2, 1)));
    when(repository.visible(eq(partner), anyInt(), anyInt())).thenReturn(List.of(new Listed(stored, "سوء الخدمة")));
    when(directory.summaries(any())).thenReturn(Map.of(actor,
        new AccountSummary(actor, "سارة أحمد", "+963900000000", "ACTIVE", AT)));
    // Switched off, so the notifier stops after looking the kind up: delivery needs a real database.
    when(notifications.setting("PARTNER_RATED"))
        .thenReturn(Optional.of(new EventSetting("PARTNER_RATED", Audience.PARTNER, false)));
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

  static void assertStatus(int status, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.uri() + " " + response.body());
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertStatus(status, response);
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  String rate(Integer stars, UUID reasonId) {
    return "{\"stars\":" + stars + ",\"reasonId\":" + (reasonId == null ? "null" : "\"" + reasonId + "\"") + "}";
  }

  List<HttpResponse<String>> memberCalls(String token) throws Exception {
    return List.of(send("GET", mine, null, token), send("PUT", mine, rate(5, null), token));
  }

  List<HttpResponse<String>> adminCalls(String token) throws Exception {
    String one = admin + "/" + stored.id();
    return List.of(send("GET", admin, null, token), send("POST", one + "/hide", "{\"reason\":\"x\"}", token),
        send("POST", one + "/restore", null, token), send("GET", reasons, null, token),
        send("POST", reasons, "{\"label\":\"x\"}", token),
        send("PUT", reasons + "/" + reason, "{\"label\":\"x\",\"active\":true,\"sortOrder\":1}", token),
        send("PUT", reasons + "/order", "{\"ids\":[\"" + reason + "\"]}", token));
  }

  @Test
  void guestsReadAPartnersRatingsWithTheRatersNameAndTheReasons() throws Exception {
    var response = send("GET", publicRatings, null, null);
    assertStatus(200, response);
    JsonNode body = JSON.readTree(response.body());
    assertEquals(partner.toString(), body.get("partnerId").asText());
    assertEquals("2.0", body.get("average").asText());
    assertEquals(1, body.get("count").asInt());
    assertEquals(5, body.get("distribution").size());
    assertEquals(1, body.get("distribution").get(1).get("count").asInt());
    assertEquals(2, body.get("distribution").get(1).get("stars").asInt());
    assertEquals(0, body.get("offset").asInt());
    assertEquals(20, body.get("limit").asInt());
    var item = body.get("items").get(0);
    assertEquals("سارة أحمد", item.get("memberName").asText());
    assertEquals(2, item.get("stars").asInt());
    assertEquals("سوء الخدمة", item.get("reasonLabel").asText());
    assertEquals("2026-12-04T09:00:00Z", item.get("updatedAt").asText());
    assertFalse(response.body().contains(actor.toString()), "no account id in public");

    when(repository.reasons(true)).thenReturn(List.of(badService));
    var listed = send("GET", "/api/v1/public/rating-reasons", null, null);
    assertStatus(200, listed);
    assertEquals("[{\"id\":\"" + reason + "\",\"label\":\"سوء الخدمة\"}]", listed.body());
    verifyNoInteractions(sessions);
  }

  @Test
  void publicQueryMistakesAndUnknownPartnersAnswerTheUniformError() throws Exception {
    for (String bad : List.of("?limit=0", "?limit=51", "?offset=-1", "?offset=10001", "?limit=many"))
      assertError(400, "INVALID_QUERY", send("GET", publicRatings + bad, null, null));
    assertError(400, "INVALID_QUERY", send("GET", "/api/v1/public/partners/not-a-uuid/ratings", null, null));
    var unknown = UUID.randomUUID();
    assertError(404, "PARTNER_NOT_FOUND", send("GET", "/api/v1/public/partners/" + unknown + "/ratings", null, null));
    for (String method : List.of("POST", "PUT", "DELETE"))
      assertStatus(401, send(method, publicRatings, "{}", null));
  }

  @Test
  void everyOtherRouteNeedsASession() throws Exception {
    for (var response : memberCalls(null)) assertStatus(401, response);
    for (var response : adminCalls(null)) assertStatus(401, response);
    assertStatus(401, send("GET", "/api/v1/partner/ratings", null, null));
    verify(repository, never()).insert(any());
  }

  @Test
  void onlyMemberAndFamilyAccountsRate() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "COURIER"))
      for (var response : memberCalls(token(role, "partner.rating.manage"))) assertStatus(403, response);
    verify(repository, never()).insert(any());
  }

  @Test
  void administrationNeedsTheRatingPermission() throws Exception {
    for (String role : List.of("MEMBER", "FAMILY_MEMBER", "PARTNER", "ADMIN"))
      for (var response : adminCalls(token(role, "partner.tier.manage", "support.manage")))
        assertStatus(403, response);
    for (String role : List.of("MEMBER", "ADMIN", "SUPER_ADMIN"))
      assertStatus(403, send("GET", "/api/v1/partner/ratings", null, token(role)));
    verify(repository, never()).update(any());
  }

  @Test
  void aMemberRatesReadsAndChangesItsRating() throws Exception {
    String access = token("MEMBER");
    when(repository.lockOwn(partner, actor)).thenReturn(Optional.empty());
    var saved = send("PUT", mine, rate(2, reason), access);
    assertStatus(200, saved);
    JsonNode body = JSON.readTree(saved.body());
    assertEquals(partner.toString(), body.get("partnerId").asText());
    assertEquals(2, body.get("stars").asInt());
    assertEquals(reason.toString(), body.get("reasonId").asText());
    assertEquals("سوء الخدمة", body.get("reasonLabel").asText());
    assertFalse(body.get("hidden").asBoolean());
    assertTrue(body.has("updatedAt") && body.has("createdAt"));
    verify(repository).insert(any());
    verify(sessions).requireRole(eq(actor), any(), eq("MEMBER"));
    verify(notifications).setting("PARTNER_RATED");

    when(repository.own(partner, actor)).thenReturn(Optional.empty());
    assertError(404, "RATING_NOT_FOUND", send("GET", mine, null, access));
    when(repository.own(partner, actor)).thenReturn(Optional.of(new Listed(stored, "سوء الخدمة")));
    var read = JSON.readTree(send("GET", mine, null, access).body());
    assertEquals(2, read.get("stars").asInt());

    String family = token("FAMILY_MEMBER");
    when(repository.lockOwn(partner, actor)).thenReturn(Optional.of(stored));
    assertStatus(200, send("PUT", mine, rate(5, null), family));
    verify(repository).update(argThat(r -> r.stars() == 5 && r.reasonId() == null));
    verify(sessions).requireRole(eq(actor), any(), eq("FAMILY_MEMBER"));
  }

  @Test
  void memberMistakesAnswerTheirCodes() throws Exception {
    String access = token("MEMBER");
    for (String body : List.of(rate(0, null), rate(6, reason), "{\"reasonId\":\"" + reason + "\"}"))
      assertError(400, "INVALID_STARS", send("PUT", mine, body, access));
    assertError(400, "REASON_REQUIRED", send("PUT", mine, rate(3, null), access));
    assertError(400, "UNKNOWN_REASON", send("PUT", mine, rate(1, UUID.randomUUID()), access));
    assertError(400, "INVALID_REQUEST", send("PUT", mine, "not json", access));
    assertError(400, "INVALID_REQUEST", send("PUT", mine, "{\"stars\":\"many\"}", access));
    assertError(400, "INVALID_QUERY", send("PUT", "/api/v1/member/partners/x/rating", rate(5, null), access));
    assertError(404, "PARTNER_NOT_FOUND", send("PUT", "/api/v1/member/partners/" + UUID.randomUUID() + "/rating",
        rate(5, null), access));
    when(partners.byId(partner)).thenReturn(Optional.of(
        new PartnerRef(partner, "SUSPENDED", "مطعم أحمد", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    assertError(404, "PARTNER_NOT_FOUND", send("PUT", mine, rate(5, null), access));
    when(repository.lockOwn(partner, actor)).thenReturn(Optional.of(stored));
    assertError(409, "PARTNER_NOT_ACTIVE", send("PUT", mine, rate(5, null), access));
    verify(repository, never()).insert(any());
    verify(repository, never()).update(any());
  }

  @Test
  void aFloodOfChangesAnswersRateLimitedWithRetryAfter() throws Exception {
    when(limiter.reserve(eq("partner-rating:" + actor), eq(20), eq(Duration.ofHours(1)))).thenReturn(600L);
    var refused = send("PUT", mine, rate(5, null), token("MEMBER"));
    assertError(429, "RATE_LIMITED", refused);
    assertEquals("600", refused.headers().firstValue("Retry-After").orElse(""));
    verify(repository, never()).insert(any());
  }

  @Test
  void thePartnerOwnerReadsItsRatings() throws Exception {
    when(partners.ownedBy(actor)).thenReturn(Optional.of(
        new PartnerRef(partner, "ACTIVE", "مطعم أحمد", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    var response = send("GET", "/api/v1/partner/ratings?limit=5", null, token("PARTNER"));
    assertStatus(200, response);
    assertEquals("سارة أحمد", JSON.readTree(response.body()).get("items").get(0).get("memberName").asText());
    verify(sessions).requireRole(eq(actor), any(), eq("PARTNER"));
  }

  @Test
  void aPartnerEmployeeReadsTheRatingsOnlyWithTheGrant() throws Exception {
    when(partners.employerOf(actor)).thenReturn(Optional.of(
        new PartnerRef(partner, "ACTIVE", "مطعم أحمد", BigDecimal.TEN, PartnerTier.REGULAR, null)));
    var allowed = send("GET", "/api/v1/partner/ratings?limit=5", null, token("PARTNER_EMPLOYEE", "partner.ratings.view"));
    assertStatus(200, allowed);
    assertEquals(partner.toString(), JSON.readTree(allowed.body()).get("partnerId").asText());
    verify(sessions).requireRole(eq(actor), any(), eq("PARTNER_EMPLOYEE"));
    verify(sessions).requirePermission(eq(actor), any(), eq("partner.ratings.view"));

    assertStatus(403, send("GET", "/api/v1/partner/ratings", null, token("PARTNER_EMPLOYEE", "catalog.read", "wallet.read")));
    assertStatus(403, send("GET", "/api/v1/partner/ratings", null, token("PARTNER_EMPLOYEE")));
    verify(partners, times(1)).employerOf(actor);
  }

  @Test
  void administrationHidesRestoresAndManagesReasons() throws Exception {
    String access = token("ADMIN", "partner.rating.manage");
    when(repository.all(null, null, 30, 0)).thenReturn(List.of(new Listed(stored, "سوء الخدمة")));
    when(repository.countAll(null, null)).thenReturn(1L);
    var list = send("GET", admin + "?limit=30", null, access);
    assertStatus(200, list);
    var item = JSON.readTree(list.body()).get("items").get(0);
    assertEquals(stored.id().toString(), item.get("id").asText());
    assertEquals("مطعم أحمد", item.get("partnerName").asText());
    assertEquals("سارة أحمد", item.get("memberName").asText());
    assertEquals("VISIBLE", item.get("status").asText());
    assertTrue(item.get("hiddenReason").isNull());
    assertError(400, "INVALID_QUERY", send("GET", admin + "?status=GONE", null, access));
    assertError(400, "INVALID_QUERY", send("GET", admin + "?partnerId=x", null, access));

    when(repository.lock(stored.id())).thenReturn(Optional.of(stored));
    when(repository.reasonLabel(reason)).thenReturn(Optional.of("سوء الخدمة"));
    var hidden = send("POST", admin + "/" + stored.id() + "/hide", "{\"reason\":\"ألفاظ مسيئة\"}", access);
    assertStatus(200, hidden);
    assertEquals("HIDDEN", JSON.readTree(hidden.body()).get("status").asText());
    verify(repository).moderation(eq(stored.id()), eq("HIDE"), eq("ألفاظ مسيئة"), eq(actor), any());
    assertError(400, "INVALID_REQUEST", send("POST", admin + "/" + stored.id() + "/hide", "{\"reason\":\" \"}", access));
    var unknown = UUID.randomUUID();
    assertError(404, "RATING_NOT_FOUND", send("POST", admin + "/" + unknown + "/restore", null, token("SUPER_ADMIN")));

    when(repository.reasonByLabel("الموقع")).thenReturn(Optional.empty());
    when(repository.nextSortOrder()).thenReturn(80);
    when(repository.insertReason(eq("الموقع"), eq(80), any())).thenReturn(new Reason(UUID.randomUUID(), "الموقع", true, 80, AT, AT));
    var created = send("POST", reasons, "{\"label\":\" الموقع \"}", access);
    assertStatus(201, created);
    assertEquals(80, JSON.readTree(created.body()).get("sortOrder").asInt());
    assertError(400, "INVALID_REQUEST", send("POST", reasons, "{\"label\":\"\"}", access));
    assertError(400, "INVALID_REQUEST", send("PUT", reasons + "/" + reason, "{\"label\":\"x\"}", access));
    when(repository.lockReason(any())).thenReturn(Optional.empty());
    assertError(404, "REASON_NOT_FOUND", send("PUT", reasons + "/" + UUID.randomUUID(),
        "{\"label\":\"x\",\"active\":false,\"sortOrder\":5}", access));
    when(repository.reasons(false)).thenReturn(List.of(badService));
    var reordered = send("PUT", reasons + "/order", "{\"ids\":[\"" + reason + "\"]}", access);
    assertStatus(200, reordered);
    assertEquals(10, JSON.readTree(reordered.body()).get(0).get("sortOrder").asInt());
    verify(sessions, atLeastOnce()).require(eq(actor), any(), eq("partner.rating.manage"));
  }
}
