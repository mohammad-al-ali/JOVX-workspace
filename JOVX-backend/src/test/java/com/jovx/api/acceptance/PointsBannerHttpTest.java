package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import com.jovx.api.ads.model.PointsBannerModels.PointsBanner;
import com.jovx.api.ads.repository.AdsRepository;
import com.jovx.api.ads.repository.PointsBannerRepository;
import com.jovx.api.catalog.service.ProductDirectoryService;
import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import com.jovx.api.partners.service.PartnerLookupService;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.io.ByteArrayOutputStream;
import java.net.URI;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.security.interfaces.RSAPrivateKey;
import java.time.Duration;
import java.time.Instant;
import java.util.*;
import java.util.concurrent.atomic.AtomicReference;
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
 * The points banner routes over real HTTP: security filter chain, JWT decoder, method security, bean validation, the
 * real service and error mapping, with local image storage. Without a database: the banner repository is an
 * in-memory stand-in (its SQL is covered by PointsBannerPostgresTest).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class PointsBannerHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String ADMIN = "/api/v1/admin/points-banner", MEMBER = "/api/v1/member/points-banner";
  static final JsonMapper JSON = JsonMapper.builder().build();
  @TempDir static Path images;
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean PointsBannerRepository repository;
  @MockitoBean AdsRepository ads;
  @MockitoBean PartnerLookupService partners;
  @MockitoBean ProductDirectoryService products;
  @MockitoBean PendingDeletionRepository pendingDeletions;
  @TestBean(name = "adsTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final AtomicReference<PointsBanner> row = new AtomicReference<>();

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
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/points_banner_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-banner-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/points_banner_http_only");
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

  /** The single row in memory: empty and off until the first save, like the migration's seed row. */
  @BeforeEach
  void anInMemoryRow() {
    row.set(new PointsBanner("", "", null, false, Audience.ALL, Instant.parse("2026-12-20T00:00:00Z"), null));
    when(repository.find()).thenAnswer(i -> row.get());
    when(repository.lock()).thenAnswer(i -> row.get());
    doAnswer(i -> {
      var b = row.get();
      row.set(new PointsBanner(i.getArgument(0), i.getArgument(1), b.imageKey(), i.getArgument(2), i.getArgument(3),
          i.getArgument(5), i.getArgument(4)));
      return null;
    }).when(repository).save(any(), any(), anyBoolean(), any(), any(), any());
    doAnswer(i -> {
      var b = row.get();
      row.set(new PointsBanner(b.title(), b.text(), i.getArgument(0), b.enabled(), b.audience(), i.getArgument(2),
          i.getArgument(1)));
      return null;
    }).when(repository).setImage(any(), any(), any());
  }

  /** The session lookup is a single mock: a token only works until the next one is made, so make it right before use. */
  java.util.function.Supplier<String> as(String role, String... permissions) {
    return () -> {
      try {
        return token(role, permissions);
      } catch (Exception e) {
        throw new IllegalStateException(e);
      }
    };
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
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).timeout(Duration.ofSeconds(20));
    if (token != null) request.header("Authorization", "Bearer " + token);
    if (body != null) request.header("Content-Type", "application/json");
    request.method(method, body == null ? HttpRequest.BodyPublishers.noBody()
        : HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8));
    return client.send(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  HttpResponse<String> upload(String token, byte[] bytes) throws Exception {
    String boundary = "jovx" + UUID.randomUUID();
    var out = new ByteArrayOutputStream();
    out.write(("--" + boundary + "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.png\"\r\n"
        + "Content-Type: image/png\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
    out.write(bytes);
    out.write(("\r\n--" + boundary + "--\r\n").getBytes(StandardCharsets.US_ASCII));
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + ADMIN + "/image"))
        .timeout(Duration.ofSeconds(20)).header("Content-Type", "multipart/form-data; boundary=" + boundary)
        .PUT(HttpRequest.BodyPublishers.ofByteArray(out.toByteArray()));
    if (token != null) request.header("Authorization", "Bearer " + token);
    return client.send(request.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
  }

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(60, 20, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  static void assertNothingToShow(HttpResponse<String> response) throws Exception {
    assertEquals(200, response.statusCode(), response.body());
    JsonNode node = JSON.readTree(response.body());
    assertFalse(node.get("visible").asBoolean(), response.body());
    for (String field : List.of("title", "text", "imageUrl")) assertTrue(node.get(field).isNull(), response.body());
  }

  static String body(String title, String text, boolean enabled) {
    return "{\"title\":\"" + title + "\",\"text\":\"" + text + "\",\"enabled\":" + enabled + "}";
  }

  @Test
  void staffSaveReadAndMembersSeeTheTextWithTheImageOnlyWhenOn() throws Exception {
    var staff = as("SUPER_ADMIN");
    var empty = send("GET", ADMIN, null, staff.get());
    assertEquals(200, empty.statusCode(), empty.body());
    assertEquals("", JSON.readTree(empty.body()).get("title").asString());
    assertFalse(JSON.readTree(empty.body()).get("visible").asBoolean());
    assertNothingToShow(send("GET", MEMBER, null, token("MEMBER")));

    var saved = send("PUT", ADMIN, body("  خصم الشتاء  ", "اجمع النقاط مع كل عملية شراء", true), staff.get());
    assertEquals(200, saved.statusCode(), saved.body());
    assertEquals("خصم الشتاء", JSON.readTree(saved.body()).get("title").asString());
    assertTrue(JSON.readTree(saved.body()).get("visible").asBoolean());

    var image = upload(staff.get(), png());
    assertEquals(200, image.statusCode(), image.body());
    String imageUrl = JSON.readTree(image.body()).get("imageUrl").asString();
    assertTrue(imageUrl.startsWith("/api/v1/public/images/ads/00000000-0000-0000-0000-00000000b001/"), imageUrl);

    for (String role : List.of("MEMBER", "FAMILY_MEMBER")) {
      var shown = send("GET", MEMBER, null, token(role));
      assertEquals(200, shown.statusCode(), shown.body());
      JsonNode node = JSON.readTree(shown.body());
      assertTrue(node.get("visible").asBoolean());
      assertEquals("خصم الشتاء", node.get("title").asString());
      assertEquals("اجمع النقاط مع كل عملية شراء", node.get("text").asString());
      assertEquals(imageUrl, node.get("imageUrl").asString());
      assertFalse(shown.body().contains("link") || shown.body().contains("url\":\"http"), "no link is stored");
    }
    var picture = send("GET", imageUrl, null, null);
    assertEquals(200, picture.statusCode());
    assertEquals("image/jpeg", picture.headers().firstValue("Content-Type").orElse(""));
    assertTrue(picture.headers().firstValue("Cache-Control").orElse("").contains("max-age=31536000"));

    // Switched off: members get nothing, administration still reads everything.
    assertEquals(200, send("PUT", ADMIN, body("خصم الشتاء", "اجمع النقاط مع كل عملية شراء", false), staff.get()).statusCode());
    assertNothingToShow(send("GET", MEMBER, null, token("MEMBER")));
    var kept = JSON.readTree(send("GET", ADMIN, null, staff.get()).body());
    assertEquals("خصم الشتاء", kept.get("title").asString());
    assertEquals(imageUrl, kept.get("imageUrl").asString());
    assertFalse(kept.get("visible").asBoolean());
  }

  static String body(String title, String text, boolean enabled, String audience) {
    return "{\"title\":\"" + title + "\",\"text\":\"" + text + "\",\"enabled\":" + enabled + ",\"audience\":\""
        + audience + "\"}";
  }

  @Test
  void eachAudienceSeesOnlyItsBanner() throws Exception {
    var staff = as("ADMIN", "ads.manage");
    var family = send("PUT", ADMIN, body("عنوان", "نص", true, "FAMILY"), staff.get());
    assertEquals(200, family.statusCode(), family.body());
    assertEquals("FAMILY", JSON.readTree(family.body()).get("audience").asString());
    assertNothingToShow(send("GET", MEMBER, null, token("MEMBER")));
    assertTrue(JSON.readTree(send("GET", MEMBER, null, token("FAMILY_MEMBER")).body()).get("visible").asBoolean());

    assertEquals(200, send("PUT", ADMIN, body("عنوان", "نص", true, "HOLDER"), staff.get()).statusCode());
    assertTrue(JSON.readTree(send("GET", MEMBER, null, token("MEMBER")).body()).get("visible").asBoolean());
    assertNothingToShow(send("GET", MEMBER, null, token("FAMILY_MEMBER")));

    // A request without an audience (an older Admin app) keeps the stored one.
    var kept = send("PUT", ADMIN, body("عنوان", "نص", true), staff.get());
    assertEquals("HOLDER", JSON.readTree(kept.body()).get("audience").asString());
    assertError(400, "INVALID_POINTS_BANNER_AUDIENCE",
        send("PUT", ADMIN, body("عنوان", "نص", true, "OTHERS"), staff.get()));
  }

  @Test
  void replacingAndRemovingTheImage() throws Exception {
    var staff = as("ADMIN", "ads.manage");
    assertEquals(200, send("PUT", ADMIN, body("عنوان", "نص", true), staff.get()).statusCode());
    String first = JSON.readTree(upload(staff.get(), png()).body()).get("imageUrl").asString();
    String second = JSON.readTree(upload(staff.get(), png()).body()).get("imageUrl").asString();
    assertNotEquals(first, second);
    assertEquals(second, JSON.readTree(send("GET", MEMBER, null, token("MEMBER")).body()).get("imageUrl").asString());
    var removed = send("DELETE", ADMIN + "/image", null, staff.get());
    assertEquals(200, removed.statusCode(), removed.body());
    assertTrue(JSON.readTree(removed.body()).get("imageUrl").isNull(), removed.body());
    var member = JSON.readTree(send("GET", MEMBER, null, token("FAMILY_MEMBER")).body());
    assertTrue(member.get("visible").asBoolean());
    assertTrue(member.get("imageUrl").isNull(), "shown without a picture");
    assertEquals(200, send("DELETE", ADMIN + "/image", null, staff.get()).statusCode(), "removing again is harmless");
    assertError(400, "IMAGE_TYPE_NOT_ALLOWED", upload(staff.get(), "plain text".getBytes(StandardCharsets.UTF_8)));
  }

  @Test
  void invalidTextIsRefused() throws Exception {
    var staff = as("SUPER_ADMIN");
    assertError(400, "INVALID_POINTS_BANNER", send("PUT", ADMIN, body("", "نص", true), staff.get()));
    assertError(400, "INVALID_POINTS_BANNER", send("PUT", ADMIN, body("عنوان", "  ", true), staff.get()));
    assertError(400, "INVALID_POINTS_BANNER_TITLE", send("PUT", ADMIN, body("ع".repeat(61), "نص", true), staff.get()));
    assertError(400, "INVALID_POINTS_BANNER_TEXT", send("PUT", ADMIN, body("عنوان", "ن".repeat(141), false), staff.get()));
    assertError(400, "INVALID_POINTS_BANNER_TEXT", send("PUT", ADMIN, body("عنوان", "سطر\\nثان", true), staff.get()));
    assertEquals(400, send("PUT", ADMIN, "{\"title\":\"a\",\"text\":\"b\"}", staff.get()).statusCode(), "enabled is required");
    assertEquals(400, send("PUT", ADMIN, body("ع".repeat(401), "نص", true), staff.get()).statusCode(), "transport bound");
    assertEquals(200, send("PUT", ADMIN, body("ع".repeat(60), "ن".repeat(140), true), staff.get()).statusCode());
    verify(repository, times(1)).save(any(), any(), anyBoolean(), any(), any(), any());
  }

  @Test
  void onlyStaffWithThePermissionManageItAndOnlyHoldersAndFamilyMembersRead() throws Exception {
    var routes = List.of(new String[] {"GET", ADMIN, null}, new String[] {"PUT", ADMIN, body("a", "b", true)},
        new String[] {"DELETE", ADMIN + "/image", null});
    for (var route : routes) assertEquals(401, send(route[0], route[1], route[2], null).statusCode(), route[1]);
    assertEquals(401, upload(null, png()).statusCode());
    assertEquals(401, send("GET", MEMBER, null, null).statusCode(), "a visitor has no points page");
    for (var access : List.of(as("MEMBER"), as("FAMILY_MEMBER"), as("PARTNER"), as("ADMIN"),
        as("ADMIN", "partner.tier.manage"), as("ADMIN_EMPLOYEE", "partner.create"))) {
      for (var route : routes) assertEquals(403, send(route[0], route[1], route[2], access.get()).statusCode(), route[1]);
      assertEquals(403, upload(access.get(), png()).statusCode());
    }
    for (String role : List.of("PARTNER", "PARTNER_EMPLOYEE", "ADMIN", "SUPER_ADMIN"))
      assertEquals(403, send("GET", MEMBER, null, token(role)).statusCode(), role);
    verify(repository, never()).save(any(), any(), anyBoolean(), any(), any(), any());
    verify(repository, never()).setImage(any(), any(), any());
  }

  @Test
  void aGrantedAdminManagesIt() throws Exception {
    var staff = as("ADMIN", "ads.manage");
    assertEquals(200, send("GET", ADMIN, null, staff.get()).statusCode());
    assertEquals(200, send("PUT", ADMIN, body("عنوان", "نص", true), staff.get()).statusCode());
    verify(repository).audit(eq(actor), eq("BANNER_SAVED_ON"), any());
    assertEquals(actor.toString(), JSON.readTree(send("GET", ADMIN, null, staff.get()).body()).get("updatedBy").asString());
  }
}
