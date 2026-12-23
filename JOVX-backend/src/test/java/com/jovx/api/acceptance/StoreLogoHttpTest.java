package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import com.jovx.api.notifications.model.NotificationModels.Audience;
import com.jovx.api.notifications.model.NotificationModels.EventSetting;
import com.jovx.api.notifications.model.NotificationModels.Notification;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.partners.model.PartnerModels.*;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.security.api.MemberAccountErasure;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.partners.repository.StoreCategoryRepository;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.security.interfaces.RSAPrivateKey;
import java.time.*;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import javax.imageio.ImageIO;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.AbstractPlatformTransactionManager;
import org.springframework.transaction.support.DefaultTransactionStatus;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * The store logo and the store links (owner decision 2026-12-23) over real HTTP: security filter chain, JWT decoder,
 * method security, bean validation, the real services and error mapping, with local image storage. Without a database:
 * the partner repository is an in-memory stand-in (its SQL is covered by StoreLogoPostgresTest, which needs
 * PostgreSQL), as are the session lookup and notifications.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class StoreLogoHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final JsonMapper JSON = JsonMapper.builder().build();
  @TempDir static Path images;
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean StoreCategoryRepository categories;
  @MockitoBean PartnerRepository partners;
  @MockitoBean CatalogRepository catalog;
  @MockitoBean com.jovx.api.ratings.repository.RatingRepository ratings;
  @MockitoBean PendingDeletionRepository pendingDeletions;
  @MockitoBean NotificationRepository notifications;
  @MockitoBean(extraInterfaces = MemberAccountErasure.class) ErasedAccounts erased;
  @TestBean(name = "partnerTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID(), partner = UUID.randomUUID(), account = UUID.randomUUID(),
      store = UUID.randomUUID();
  /** The one store: logo, pending, status, reason. */
  final String[] state = new String[4];
  /** What each token's session grants, so one test can hold several tokens. */
  final Map<String, List<String>> grants = new ConcurrentHashMap<>();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(new AbstractPlatformTransactionManager() {
      @Override protected Object doGetTransaction() { return new Object(); }
      @Override protected void doBegin(Object transaction, TransactionDefinition definition) { }
      @Override protected void doCommit(DefaultTransactionStatus status) { }
      @Override protected void doRollback(DefaultTransactionStatus status) { }
    });
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/store_logo_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-store-logos-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/store_logo_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.storage.local-dir", () -> images.toString());
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
    r.add("jovx.ads.receipt-cleanup-enabled", () -> "false");
    r.add("jovx.cache.redis-url", () -> "");
  }
  String token(String role, String... permissions) throws Exception {
    var authorities = new ArrayList<>(List.of("ROLE_" + role));
    authorities.addAll(List.of(permissions));
    String session = UUID.randomUUID().toString();
    grants.put(session, List.copyOf(authorities));
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(actor.toString())
        .claim("sid", session).claim("token_use", "access").claim("role", role)
        .jwtID(UUID.randomUUID().toString()).issueTime(Date.from(now)).notBeforeTime(Date.from(now))
        .expirationTime(Date.from(now.plusSeconds(300))).build();
    var jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claims);
    jwt.sign(new RSASSASigner((RSAPrivateKey) KEYS.getPrivate()));
    return jwt.serialize();
  }

  HttpResponse<String> send(String method, String path, String body, String token) throws Exception {
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).timeout(Duration.ofSeconds(20));
    if (token != null) request.header("Authorization", "Bearer " + token);
    if (body != null) request.header("Content-Type", "application/json");
    request.method(method, body == null ? HttpRequest.BodyPublishers.noBody()
        : HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8));
    return client.send(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  HttpResponse<String> upload(String path, String token, byte[] bytes) throws Exception {
    String boundary = "jovx" + UUID.randomUUID();
    var out = new ByteArrayOutputStream();
    out.write(("--" + boundary + "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.png\"\r\n"
        + "Content-Type: image/png\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
    out.write(bytes);
    out.write(("\r\n--" + boundary + "--\r\n").getBytes(StandardCharsets.US_ASCII));
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).timeout(Duration.ofSeconds(20))
        .header("Content-Type", "multipart/form-data; boundary=" + boundary)
        .PUT(HttpRequest.BodyPublishers.ofByteArray(out.toByteArray()));
    if (token != null) request.header("Authorization", "Bearer " + token);
    return client.send(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(48, 48, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  @BeforeEach
  void anInMemoryStore() {
    Arrays.fill(state, null);
    when(sessions.authorities(any())).thenAnswer(i ->
        grants.get(i.<org.springframework.security.oauth2.jwt.Jwt>getArgument(0).getClaimAsString("sid")));
    when(notifications.setting("STORE_LOGO_REVIEWED"))
        .thenReturn(Optional.of(new EventSetting("STORE_LOGO_REVIEWED", Audience.PARTNER, true)));
    state[2] = "NONE";
    var owner = new Owner(partner, account, "ACTIVE", BigDecimal.TEN, null, null, null, null);
    when(partners.activeOwner(eq(actor), anyBoolean())).thenReturn(Optional.of(owner));
    when(partners.findOwner(partner)).thenReturn(Optional.of(owner));
    when(partners.lockOwner(partner)).thenReturn(Optional.of(owner));
    when(partners.lockStoreLogo(any(), any())).thenAnswer(i ->
        store.equals(i.getArgument(0)) && (i.getArgument(1) == null || partner.equals(i.getArgument(1)))
            ? Optional.of(new StoreLogoState(state[0], state[1], state[2], state[3], "متجر", "ACTIVE")) : Optional.empty());
    doAnswer(i -> { state[1] = i.getArgument(1); state[2] = "PENDING"; state[3] = null; return null; })
        .when(partners).submitLogo(any(), any(), any());
    doAnswer(i -> { state[0] = i.getArgument(1); state[1] = i.getArgument(2); state[2] = i.getArgument(3);
        state[3] = i.getArgument(4); return null; }).when(partners).setLogoState(any(), any(), any(), any(), any(), any());
  }

  String logos(UUID id) { return "/api/v1/partner/stores/" + id + "/logo"; }

  String review(UUID partnerId, UUID id, String verb) {
    return "/api/v1/admin/partners/" + partnerId + "/stores/" + id + "/logo/" + verb;
  }

  static long countFiles() throws Exception {
    try (var files = Files.walk(images)) {
      return files.filter(Files::isRegularFile).count();
    }
  }

  boolean stored(String url) {
    return url != null && Files.isRegularFile(images.resolve(url.substring("/api/v1/public/images/".length())));
  }

  // ---- security ----

  @Test
  void theOwnerRoutesNeedAPartnerAndTheAdministrationRoutesNeedStoreManagement() throws Exception {
    var routes = List.of(
        new String[] {"DELETE", logos(store), null},
        new String[] {"POST", review(partner, store, "approval"), null},
        new String[] {"POST", review(partner, store, "rejection"), "{\"reason\":\"x\"}"});
    for (var route : routes) assertEquals(401, send(route[0], route[1], route[2], null).statusCode(), route[1]);
    assertEquals(401, upload(logos(store), null, png()).statusCode());
    for (String access : List.of(token("MEMBER"), token("PARTNER_EMPLOYEE", "catalog.submit"), token("ADMIN", "partner.store.manage"))) {
      assertEquals(403, send("DELETE", logos(store), null, access).statusCode());
      assertEquals(403, upload(logos(store), access, png()).statusCode());
    }
    for (String access : List.of(token("MEMBER"), token("PARTNER"), token("ADMIN"), token("ADMIN", "partner.create"),
        token("ADMIN", "catalog.review"))) {
      assertEquals(403, send("POST", review(partner, store, "approval"), null, access).statusCode());
      assertEquals(403, send("POST", review(partner, store, "rejection"), "{\"reason\":\"x\"}", access).statusCode());
    }
    verify(partners, never()).submitLogo(any(), any(), any());
    verify(partners, never()).setLogoState(any(), any(), any(), any(), any(), any());
  }

  @Test
  void theLocalLogoRouteIsPublicAndOnlyForLogos() throws Exception {
    assertEquals(404, send("GET", "/api/v1/public/images/store-logos/" + store + "/" + UUID.randomUUID() + ".jpg", null, null)
        .statusCode());
    assertEquals(401, send("GET", "/api/v1/public/images/store-logos/x/y/z.jpg", null, null).statusCode());
  }

  // ---- the journey ----

  @Test
  void aLogoIsPublicOnlyAfterApprovalAndAReplacementKeepsTheApprovedOneUntilThen() throws Exception {
    String owner = token("PARTNER"), staff = token("ADMIN", "partner.store.manage");

    var first = upload(logos(store), owner, png());
    assertEquals(200, first.statusCode(), first.body());
    var view = JSON.readTree(first.body());
    assertEquals(store.toString(), view.get("storeId").asString());
    assertEquals("PENDING", view.get("logoReviewStatus").asString());
    assertTrue(view.get("logoUrl").isNull(), "nothing public before approval");
    String pending = view.get("pendingLogoUrl").asString();
    assertTrue(pending.startsWith("/api/v1/public/images/store-logos/" + store + "/"), pending);
    assertTrue(stored(pending));

    var approved = send("POST", review(partner, store, "approval"), null, staff);
    assertEquals(200, approved.statusCode(), approved.body());
    var live = JSON.readTree(approved.body());
    assertEquals(pending, live.get("logoUrl").asString());
    assertTrue(live.get("pendingLogoUrl").isNull());
    assertEquals("APPROVED", live.get("logoReviewStatus").asString());
    var picture = send("GET", pending, null, null);
    assertEquals(200, picture.statusCode());
    assertEquals("image/jpeg", picture.headers().firstValue("Content-Type").orElse(""));
    var inbox = org.mockito.ArgumentCaptor.forClass(Notification.class);
    verify(notifications).insert(inbox.capture());
    assertEquals(account, inbox.getValue().accountId());
    assertEquals("STORE_LOGO_REVIEWED", inbox.getValue().kind());
    assertEquals(Map.of("storeId", store.toString()), inbox.getValue().data());
    // A retried approval answers the same state and notifies nobody again.
    assertEquals(200, send("POST", review(partner, store, "approval"), null, staff).statusCode());
    verify(notifications, times(1)).insert(any());

    var replacement = JSON.readTree(upload(logos(store), owner, png()).body());
    assertEquals(pending, replacement.get("logoUrl").asString(), "the approved logo stays public");
    String second = replacement.get("pendingLogoUrl").asString();
    assertNotEquals(pending, second);

    var refused = send("POST", review(partner, store, "rejection"), "{\"reason\":\"  الصورة غير واضحة \"}", staff);
    assertEquals(200, refused.statusCode(), refused.body());
    var after = JSON.readTree(refused.body());
    assertEquals("REJECTED", after.get("logoReviewStatus").asString());
    assertEquals("الصورة غير واضحة", after.get("logoReviewReason").asString());
    assertEquals(pending, after.get("logoUrl").asString());
    assertTrue(after.get("pendingLogoUrl").isNull());
    verify(notifications, times(2)).insert(inbox.capture());
    assertTrue(inbox.getValue().body().contains("الصورة غير واضحة"));
    assertFalse(stored(second), "the refused image is deleted");
    assertTrue(stored(pending));
    assertError(409, "LOGO_NOT_PENDING", send("POST", review(partner, store, "approval"), null, staff));
    assertError(409, "LOGO_NOT_PENDING", send("POST", review(partner, store, "rejection"), "{\"reason\":\"other\"}", staff));

    // DELETE: the refusal note first, then the approved logo.
    var dismissed = JSON.readTree(send("DELETE", logos(store), null, owner).body());
    assertEquals("NONE", dismissed.get("logoReviewStatus").asString());
    assertEquals(pending, dismissed.get("logoUrl").asString());
    var removed = send("DELETE", logos(store), null, owner);
    assertEquals(200, removed.statusCode(), removed.body());
    assertTrue(JSON.readTree(removed.body()).get("logoUrl").isNull());
    assertFalse(stored(pending));
  }

  @Test
  void deleteRemovesAWaitingSubmissionAndKeepsTheApprovedLogo() throws Exception {
    String owner = token("PARTNER"), staff = token("ADMIN", "partner.store.manage");
    upload(logos(store), owner, png());
    send("POST", review(partner, store, "approval"), null, staff);
    var waiting = JSON.readTree(upload(logos(store), owner, png()).body());
    String approvedUrl = waiting.get("logoUrl").asString(), pending = waiting.get("pendingLogoUrl").asString();
    var removed = JSON.readTree(send("DELETE", logos(store), null, owner).body());
    assertEquals(approvedUrl, removed.get("logoUrl").asString());
    assertTrue(removed.get("pendingLogoUrl").isNull());
    assertEquals("NONE", removed.get("logoReviewStatus").asString());
    assertFalse(stored(pending));
    assertTrue(stored(approvedUrl));
  }

  @Test
  void aSecondUploadReplacesTheWaitingImageAndDeletesIt() throws Exception {
    String owner = token("PARTNER");
    String one = JSON.readTree(upload(logos(store), owner, png()).body()).get("pendingLogoUrl").asString();
    String two = JSON.readTree(upload(logos(store), owner, png()).body()).get("pendingLogoUrl").asString();
    assertNotEquals(one, two);
    assertFalse(stored(one));
    assertTrue(stored(two));
  }

  // ---- errors ----

  @Test
  void badImagesAreRefusedWithTheProductPipelineCodesAndStoreNothing() throws Exception {
    String owner = token("PARTNER");
    long before = countFiles();
    assertError(400, "IMAGE_TYPE_NOT_ALLOWED", upload(logos(store), owner, "<html>".getBytes(StandardCharsets.US_ASCII)));
    assertError(400, "IMAGE_UNREADABLE", upload(logos(store), owner, Arrays.copyOf(png(), 40)));
    assertError(400, "IMAGE_TOO_LARGE", upload(logos(store), owner, new byte[2 * 1024 * 1024 + 1]));
    verify(partners, never()).submitLogo(any(), any(), any());
    assertEquals(before, countFiles());
  }

  @Test
  void anotherPartnersStoreIsNotFoundAndARejectionNeedsAReason() throws Exception {
    String owner = token("PARTNER"), staff = token("ADMIN", "partner.store.manage");
    var other = UUID.randomUUID();
    assertError(404, "STORE_NOT_FOUND", upload(logos(other), owner, png()));
    assertError(404, "STORE_NOT_FOUND", send("DELETE", logos(other), null, owner));
    assertError(404, "STORE_NOT_FOUND", send("POST", review(partner, other, "approval"), null, staff));
    assertError(404, "PARTNER_NOT_FOUND", send("POST", review(UUID.randomUUID(), store, "approval"), null, staff));
    upload(logos(store), owner, png());
    for (String bad : List.of("{}", "{\"reason\":\"\"}", "{\"reason\":\"   \"}", "{\"reason\":\"" + "x".repeat(301) + "\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", review(partner, store, "rejection"), bad, staff));
    assertEquals("PENDING", state[2]);
  }

  // ---- the store links on the owner's store route ----

  @Test
  void theOwnerEditsTheLinksAndEachFailureHasItsOwnCode() throws Exception {
    String owner = token("PARTNER");
    var category = UUID.randomUUID(); var city = UUID.randomUUID(); var address = UUID.randomUUID();
    when(partners.lockStore(store, partner)).thenReturn(Optional.of("ACTIVE"));
    when(partners.storeCategory(store)).thenReturn(Optional.of(category));
    when(partners.categoryExists(category)).thenReturn(true);
    when(partners.addressBelongsToCity(address, city)).thenReturn(true);
    String base = "\"name\":\"متجر\",\"categoryId\":\"" + category + "\",\"cityId\":\"" + city + "\",\"addressId\":\"" + address + "\"";
    String path = "/api/v1/partner/stores/" + store;
    var ok = send("PUT", path, "{" + base + ",\"instagramUrl\":\" https://instagram.com/a \",\"facebookUrl\":\"\"}", owner);
    assertEquals(204, ok.statusCode(), ok.body());
    var data = org.mockito.ArgumentCaptor.forClass(StoreData.class);
    verify(partners).updateStore(eq(store), data.capture());
    assertEquals("https://instagram.com/a", data.getValue().instagramUrl());
    assertEquals("", data.getValue().facebookUrl());
    assertNull(data.getValue().websiteUrl());
    assertError(400, "INVALID_INSTAGRAM_URL", send("PUT", path, "{" + base + ",\"instagramUrl\":\"https://facebook.com/a\"}", owner));
    assertError(400, "INVALID_FACEBOOK_URL", send("PUT", path, "{" + base + ",\"facebookUrl\":\"http://x.com/a\"}", owner));
    assertError(400, "INVALID_WEBSITE_URL", send("PUT", path, "{" + base + ",\"websiteUrl\":\"http://localhost:8080\"}", owner));
    assertError(400, "INVALID_WEBSITE_URL", send("PUT", path, "{" + base + ",\"websiteUrl\":\"" + "https://a.com/" + "x".repeat(300) + "\"}", owner));
    verify(partners, times(1)).updateStore(any(), any());
  }
}
