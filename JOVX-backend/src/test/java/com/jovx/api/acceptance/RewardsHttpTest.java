package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import com.jovx.api.membership.api.MemberScans.ScannedMember;
import com.jovx.api.membership.service.MemberAccessPolicy;
import com.jovx.api.membership.service.MemberRecordsService;
import com.jovx.api.membership.service.MemberScanService;
import com.jovx.api.notifications.service.NotificationService;
import com.jovx.api.points.service.PointsCreditService;
import com.jovx.api.rewards.InMemoryRewards;
import com.jovx.api.rewards.repository.RewardsRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.security.api.MemberAccountErasure;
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
import tools.jackson.databind.json.JsonMapper;

/**
 * The points store routes over real HTTP: security filter chain, JWT decoder, method security, bean validation, the real
 * services and error mapping, with local image storage. Without a database: the repository is an in-memory stand-in
 * (its SQL is covered by RewardsPostgresTest, which needs PostgreSQL), as are the session, membership, points and
 * notification neighbours.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class RewardsHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String PUBLIC = "/api/v1/public/rewards/products", MEMBER = "/api/v1/member/rewards/reservations";
  static final String ADMIN = "/api/v1/admin/rewards", PICKUPS = "/api/v1/admin/rewards/pickups";
  static final JsonMapper JSON = JsonMapper.builder().build();
  static final InMemoryRewards DB = new InMemoryRewards();
  /** What each token's session grants, by token id, so several tokens of different roles can be used in one test. */
  static final Map<String, List<String>> GRANTS = new java.util.concurrent.ConcurrentHashMap<>();
  @TempDir static Path images;
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean RewardsRepository repository;
  @MockitoBean PendingDeletionRepository pendingDeletions;
  @MockitoBean MemberAccessPolicy standing;
  @MockitoBean MemberScanService scans;
  @MockitoBean MemberRecordsService records;
  @MockitoBean PointsCreditService points;
  @MockitoBean NotificationService notifier;
  @MockitoBean AccountDirectory directory;
  @MockitoBean(extraInterfaces = MemberAccountErasure.class) ErasedAccounts erased;
  @TestBean(name = "rewardsTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final UUID cardId = UUID.randomUUID();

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
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/rewards_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-rewards-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/rewards_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.storage.local-dir", () -> images.toString());
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
    r.add("jovx.ads.receipt-cleanup-enabled", () -> "false");
    r.add("jovx.rewards.expiry-enabled", () -> "false");
    r.add("jovx.rewards.reminders-enabled", () -> "false");
    r.add("jovx.cache.redis-url", () -> "");
  }

  @BeforeEach
  void anInMemoryStore() {
    DB.clear();
    DB.install(repository);
    when(sessions.authorities(any())).thenAnswer(i -> GRANTS.get(i.<org.springframework.security.oauth2.jwt.Jwt>getArgument(0).getId()));
    when(records.hold(any())).thenReturn(true);
    when(erased.erased(any())).thenReturn(false);
    when(standing.termActive(any())).thenReturn(true);
    when(standing.canTransact(any())).thenReturn(true);
    when(points.debit(any(), anyLong(), any(), any(), any())).thenReturn(true);
    when(notifier.notify(any(), any(), any(), any(), any(), any())).thenReturn(true);
    when(scans.consumeQr(eq("JX2.good"), any())).thenReturn(Optional.of(holder(actor)));
    when(scans.byCard("CARD-1")).thenReturn(Optional.of(holder(actor)));
    when(scans.holdForSale(cardId)).thenAnswer(i -> Optional.of(holder(actor)));
  }

  ScannedMember holder(UUID account) {
    return new ScannedMember(account, cardId, "M-1", "****1234", true, true);
  }

  String token(String role, String... permissions) throws Exception {
    var authorities = new ArrayList<>(List.of("ROLE_" + role));
    authorities.addAll(List.of(permissions));
    String jti = UUID.randomUUID().toString();
    GRANTS.put(jti, List.copyOf(authorities));
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(actor.toString())
        .claim("sid", UUID.randomUUID().toString()).claim("token_use", "access").claim("role", role)
        .jwtID(jti).issueTime(Date.from(now)).notBeforeTime(Date.from(now))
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
    ImageIO.write(new java.awt.image.BufferedImage(60, 20, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  static String productBody(UUID requestId, String name, int stock, String visibility, Integer months) {
    return "{\"requestId\":\"" + requestId + "\",\"name\":\"" + name + "\",\"description\":\"وصف\",\"pointsPrice\":500,"
        + "\"stock\":" + stock + ",\"pickupPlace\":\"فرع الميدان\","
        + (months == null ? "" : "\"pickupMonths\":" + months + ",") + "\"visibility\":\"" + visibility + "\"}";
  }

  UUID product(String access, String name, int stock, String visibility) throws Exception {
    var created = send("POST", ADMIN + "/products", productBody(UUID.randomUUID(), name, stock, visibility, null), access);
    assertEquals(201, created.statusCode(), created.body());
    return UUID.fromString(JSON.readTree(created.body()).get("id").asString());
  }

  static String reserveBody(UUID requestId, UUID productId) {
    return "{\"requestId\":\"" + requestId + "\",\"productId\":\"" + productId + "\"}";
  }

  // ---- public ----

  @Test
  void guestsMembersAndFamilyMembersSeeOnlyPublishedProductsWithAPieceLeft() throws Exception {
    String admin = token("SUPER_ADMIN");
    var shown = product(admin, "سماعة", 3, "PUBLISHED");
    product(admin, "مخفي", 3, "HIDDEN");
    product(admin, "نفد", 0, "PUBLISHED");
    assertEquals(200, upload(ADMIN + "/products/" + shown + "/image", admin, png()).statusCode());

    for (String access : Arrays.asList(null, token("MEMBER"), token("FAMILY_MEMBER"))) {
      var list = send("GET", PUBLIC, null, access);
      assertEquals(200, list.statusCode(), list.body());
      var page = JSON.readTree(list.body());
      assertEquals(1, page.get("total").asInt());
      var item = page.get("items").get(0);
      assertEquals(shown.toString(), item.get("id").asString());
      assertEquals("سماعة", item.get("name").asString());
      assertEquals(500, item.get("pointsPrice").asLong());
      assertEquals("فرع الميدان", item.get("pickupPlace").asString());
      assertEquals(3, item.get("pickupMonths").asInt(), "omitted months default to 3");
      assertFalse(item.has("stock"), "the stock is not public");
      var picture = send("GET", item.get("imageUrl").asString(), null, access);
      assertEquals(200, picture.statusCode());
      assertEquals("image/jpeg", picture.headers().firstValue("Content-Type").orElse(""));
      assertEquals(200, send("GET", PUBLIC + "/" + shown, null, access).statusCode());
    }
    assertError(404, "REWARD_PRODUCT_NOT_FOUND", send("GET", PUBLIC + "/" + UUID.randomUUID(), null, null));
    for (var hiddenOrEmpty : DB.products.values().stream().filter(p -> !p.id().equals(shown)).toList())
      assertError(404, "REWARD_PRODUCT_NOT_FOUND", send("GET", PUBLIC + "/" + hiddenOrEmpty.id(), null, null));
    assertError(400, "INVALID_QUERY", send("GET", PUBLIC + "?limit=101", null, null));
    assertError(400, "INVALID_QUERY", send("GET", PUBLIC + "?offset=-1", null, null));
    assertEquals(404, send("GET", "/api/v1/public/images/rewards/" + UUID.randomUUID() + "/" + UUID.randomUUID() + ".jpg",
        null, null).statusCode());
  }

  @Test
  void onlyReadingTheStoreIsPublic() throws Exception {
    for (String method : List.of("POST", "PUT", "DELETE"))
      assertEquals(401, send(method, PUBLIC, "{}", null).statusCode(), method);
    assertEquals(401, send("GET", "/api/v1/public/rewards/reservations", null, null).statusCode());
    assertEquals(401, send("POST", MEMBER, reserveBody(UUID.randomUUID(), UUID.randomUUID()), null).statusCode());
    assertEquals(401, send("GET", MEMBER, null, null).statusCode());
  }

  // ---- members ----

  @Test
  void aCardHolderReservesAndReadsTheOwnReservationsAndAFamilyMemberIsRefused() throws Exception {
    String admin = token("SUPER_ADMIN");
    var id = product(admin, "سماعة", 2, "PUBLISHED");
    var request = UUID.randomUUID();
    String holder = token("MEMBER");

    var made = send("POST", MEMBER, reserveBody(request, id), holder);
    assertEquals(201, made.statusCode(), made.body());
    var view = JSON.readTree(made.body());
    assertEquals("READY", view.get("status").asString());
    assertEquals("سماعة", view.get("productName").asString());
    assertEquals(500, view.get("pointsPaid").asLong());
    assertEquals("فرع الميدان", view.get("pickupPlace").asString());
    assertTrue(view.get("lastDay").asString().matches("\\d{4}-\\d{2}-\\d{2}"), view.get("lastDay").asString());
    verify(points).debit(eq(actor), eq(500L), eq("REWARD_RESERVED"), eq(UUID.fromString(view.get("id").asString())), any());
    verify(sessions, atLeastOnce()).requireRole(eq(actor), any(), eq("MEMBER"));

    var retry = send("POST", MEMBER, reserveBody(request, id), holder);
    assertEquals(201, retry.statusCode());
    assertEquals(view.get("id").asString(), JSON.readTree(retry.body()).get("id").asString());
    verify(points, times(1)).debit(any(), anyLong(), any(), any(), any());
    assertEquals(1, DB.products.get(id).stock());

    var mine = JSON.readTree(send("GET", MEMBER, null, holder).body());
    assertEquals(1, mine.get("total").asInt());
    assertEquals(view.get("id").asString(), mine.get("items").get(0).get("id").asString());
    assertEquals(0, JSON.readTree(send("GET", MEMBER + "?status=DELIVERED", null, holder).body()).get("total").asInt());
    assertError(400, "INVALID_REWARD_STATUS", send("GET", MEMBER + "?status=OLD", null, holder));

    String family = token("FAMILY_MEMBER");
    assertError(403, "REWARD_FAMILY_NOT_ALLOWED", send("POST", MEMBER, reserveBody(UUID.randomUUID(), id), family));
    assertEquals(403, send("GET", MEMBER, null, family).statusCode());
    assertEquals(1, DB.products.get(id).stock());
    for (String other : List.of(token("PARTNER"), token("SUPER_ADMIN"), token("ADMIN", "rewards.manage"))) {
      assertEquals(403, send("POST", MEMBER, reserveBody(UUID.randomUUID(), id), other).statusCode());
      assertEquals(403, send("GET", MEMBER, null, other).statusCode());
    }
  }

  @Test
  void reservationRefusalsKeepTheirOwnCodes() throws Exception {
    String admin = token("SUPER_ADMIN");
    var empty = product(admin, "نفد", 0, "PUBLISHED");
    var hidden = product(admin, "مخفي", 4, "HIDDEN");
    var ok = product(admin, "متاح", 4, "PUBLISHED");
    String holder = token("MEMBER");

    assertError(409, "REWARD_OUT_OF_STOCK", send("POST", MEMBER, reserveBody(UUID.randomUUID(), empty), holder));
    assertError(404, "REWARD_PRODUCT_NOT_FOUND", send("POST", MEMBER, reserveBody(UUID.randomUUID(), hidden), holder));
    assertError(404, "REWARD_PRODUCT_NOT_FOUND", send("POST", MEMBER, reserveBody(UUID.randomUUID(), UUID.randomUUID()), holder));
    when(points.debit(any(), anyLong(), any(), any(), any())).thenReturn(false);
    assertError(409, "INSUFFICIENT_POINTS", send("POST", MEMBER, reserveBody(UUID.randomUUID(), ok), holder));
    when(standing.canTransact(any())).thenReturn(false);
    assertError(409, "CARD_NOT_ACTIVE", send("POST", MEMBER, reserveBody(UUID.randomUUID(), ok), holder));
    when(standing.termActive(any())).thenReturn(false);
    assertError(409, "MEMBERSHIP_EXPIRED", send("POST", MEMBER, reserveBody(UUID.randomUUID(), ok), holder));
    for (String bad : List.of("{}", "{\"requestId\":\"x\",\"productId\":\"y\"}", "not json",
        "{\"requestId\":\"" + UUID.randomUUID() + "\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", MEMBER, bad, holder));
  }

  // ---- administration ----

  @Test
  void administrationRoutesNeedASessionAndTheirOwnPermission() throws Exception {
    var id = UUID.randomUUID();
    var manage = List.of(
        new String[] {"GET", ADMIN + "/products", null},
        new String[] {"POST", ADMIN + "/products", productBody(UUID.randomUUID(), "a", 1, "HIDDEN", null)},
        new String[] {"GET", ADMIN + "/products/" + id, null},
        new String[] {"PUT", ADMIN + "/products/" + id,
            "{\"name\":\"a\",\"pointsPrice\":5,\"stock\":1,\"expectedStock\":1,\"pickupPlace\":\"p\","
            + "\"pickupMonths\":3}"},
        new String[] {"PUT", ADMIN + "/products/" + id + "/visibility", "{\"visibility\":\"HIDDEN\"}"},
        new String[] {"GET", ADMIN + "/reservations", null},
        new String[] {"GET", ADMIN + "/reservations/" + id, null},
        new String[] {"POST", ADMIN + "/reservations/" + id + "/cancellation", "{\"reason\":\"x\"}"});
    var handover = List.of(
        new String[] {"POST", PICKUPS + "/scans", "{\"code\":\"JX2.good\"}"},
        new String[] {"POST", PICKUPS + "/" + id + "/deliveries", "{\"reservationId\":\"" + id + "\"}"});
    for (var route : manage) assertEquals(401, send(route[0], route[1], route[2], null).statusCode(), route[1]);
    for (var route : handover) assertEquals(401, send(route[0], route[1], route[2], null).statusCode(), route[1]);
    assertEquals(401, upload(ADMIN + "/products/" + id + "/image", null, png()).statusCode());

    for (String access : List.of(token("MEMBER"), token("FAMILY_MEMBER"), token("PARTNER"), token("ADMIN"),
        token("ADMIN", "ads.manage"), token("ADMIN", "rewards.handover"))) {
      for (var route : manage) assertEquals(403, send(route[0], route[1], route[2], access).statusCode(), route[1]);
      assertEquals(403, upload(ADMIN + "/products/" + id + "/image", access, png()).statusCode());
    }
    for (String access : List.of(token("MEMBER"), token("FAMILY_MEMBER"), token("PARTNER"), token("ADMIN"),
        token("ADMIN", "ads.manage"), token("ADMIN", "rewards.manage")))
      for (var route : handover) assertEquals(403, send(route[0], route[1], route[2], access).statusCode(), route[1]);
    verifyNoInteractions(repository);
  }

  @Test
  void aGrantedAdminManagesTheStoreAndEveryChangeIsAudited() throws Exception {
    String access = token("ADMIN", "rewards.manage");
    var request = UUID.randomUUID();
    var created = send("POST", ADMIN + "/products", productBody(request, "  سماعة  ", 7, "HIDDEN", 5), access);
    assertEquals(201, created.statusCode(), created.body());
    var view = JSON.readTree(created.body());
    var id = view.get("id").asString();
    assertEquals(5, view.get("pickupMonths").asInt());
    assertEquals("HIDDEN", view.get("visibility").asString());
    assertFalse(view.get("shown").asBoolean());
    assertEquals(id, JSON.readTree(send("POST", ADMIN + "/products", productBody(request, "x", 1, "PUBLISHED", 1), access).body())
        .get("id").asString(), "a retried creation returns the same product");
    assertEquals(1, DB.products.size());

    assertError(400, "INVALID_REWARD_NAME",
        send("POST", ADMIN + "/products", productBody(UUID.randomUUID(), "a\\nb", 1, "HIDDEN", null), access));
    assertError(400, "INVALID_REWARD_VISIBILITY",
        send("POST", ADMIN + "/products", productBody(UUID.randomUUID(), "a", 1, "SHOWN", null), access));
    for (String bad : List.of(productBody(UUID.randomUUID(), "a", -1, "HIDDEN", null),
        productBody(UUID.randomUUID(), "a", 1, "HIDDEN", 0), productBody(UUID.randomUUID(), "a", 1, "HIDDEN", 61),
        productBody(UUID.randomUUID(), "a", 1, "HIDDEN", null).replace("\"pointsPrice\":500", "\"pointsPrice\":0"),
        productBody(UUID.randomUUID(), "a", 1, "HIDDEN", null).replace("\"pickupPlace\":\"فرع الميدان\",", ""),
        "{\"name\":\"x\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", ADMIN + "/products", bad, access));

    // Another administrator's view is stale: the stock is 7, not 3.
    assertError(409, "REWARD_STOCK_CHANGED", send("PUT", ADMIN + "/products/" + id,
        "{\"name\":\"x\",\"pointsPrice\":800,\"stock\":9,\"expectedStock\":3,\"pickupPlace\":\"p\",\"pickupMonths\":6}", access));
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN + "/products/" + id,
        "{\"name\":\"x\",\"pointsPrice\":800,\"stock\":9,\"pickupPlace\":\"p\",\"pickupMonths\":6}", access));
    var edited = send("PUT", ADMIN + "/products/" + id,
        "{\"name\":\"سماعة 2\",\"pointsPrice\":800,\"stock\":9,\"expectedStock\":7,\"pickupPlace\":\"فرع المزة\",\"pickupMonths\":6}", access);
    assertEquals(200, edited.statusCode(), edited.body());
    assertEquals(9, JSON.readTree(edited.body()).get("stock").asInt());
    assertEquals(200, upload(ADMIN + "/products/" + id + "/image", access, png()).statusCode());
    assertError(400, "IMAGE_TYPE_NOT_ALLOWED",
        upload(ADMIN + "/products/" + id + "/image", access, "<html>".getBytes(StandardCharsets.US_ASCII)));
    var shown = send("PUT", ADMIN + "/products/" + id + "/visibility", "{\"visibility\":\"PUBLISHED\"}", access);
    assertTrue(JSON.readTree(shown.body()).get("shown").asBoolean());
    assertEquals(1, JSON.readTree(send("GET", PUBLIC, null, null).body()).get("total").asInt());
    assertError(400, "INVALID_REWARD_VISIBILITY",
        send("PUT", ADMIN + "/products/" + id + "/visibility", "{\"visibility\":\"x\"}", access));
    assertError(404, "REWARD_PRODUCT_NOT_FOUND", send("GET", ADMIN + "/products/" + UUID.randomUUID(), null, access));
    assertEquals(1, JSON.readTree(send("GET", ADMIN + "/products?visibility=PUBLISHED", null, access).body()).get("total").asInt());
    assertError(400, "INVALID_REWARD_VISIBILITY", send("GET", ADMIN + "/products?visibility=x", null, access));

    assertEquals(List.of("PRODUCT_CREATED", "PRODUCT_UPDATED", "STOCK_CHANGED", "PRODUCT_IMAGE_CHANGED", "PRODUCT_SHOWN"),
        DB.audits.stream().map(InMemoryRewards.Audit::action).toList());
    assertTrue(DB.audits.stream().allMatch(a -> a.actor().equals(actor)));
    verify(sessions, atLeast(5)).require(eq(actor), any(), eq("rewards.manage"));
  }

  @Test
  void theWholeJourneyFromProductToHandOverAndCancellation() throws Exception {
    String admin = token("SUPER_ADMIN");
    var id = product(admin, "سماعة", 3, "PUBLISHED");
    String holder = token("MEMBER");
    var first = JSON.readTree(send("POST", MEMBER, reserveBody(UUID.randomUUID(), id), holder).body()).get("id").asString();
    var second = JSON.readTree(send("POST", MEMBER, reserveBody(UUID.randomUUID(), id), holder).body()).get("id").asString();
    assertEquals(1, DB.products.get(id).stock());

    // The operations log.
    var logResponse = send("GET", ADMIN + "/reservations?status=READY&productId=" + id, null, admin);
    assertEquals(200, logResponse.statusCode(), logResponse.body());
    var log = JSON.readTree(logResponse.body());
    assertEquals(2, log.get("total").asInt());
    assertEquals(0, JSON.readTree(send("GET", ADMIN + "/reservations?status=DELIVERED", null, admin).body()).get("total").asInt());
    assertEquals(2, JSON.readTree(send("GET", ADMIN + "/reservations?memberId=" + actor, null, admin).body()).get("total").asInt());
    assertEquals(0, JSON.readTree(send("GET", ADMIN + "/reservations?deadlineFrom=2099-01-01", null, admin).body()).get("total").asInt());
    assertError(400, "INVALID_DATE_RANGE", send("GET", ADMIN + "/reservations?deadlineFrom=nope", null, admin));
    assertError(400, "INVALID_REWARD_STATUS", send("GET", ADMIN + "/reservations?status=x", null, admin));

    // Hand-over: a scan with the right permission, then the delivery with the scan's id.
    String staff = token("ADMIN", "rewards.handover");
    assertError(400, "MEMBER_SCAN_INVALID", send("POST", PICKUPS + "/scans", "{\"code\":\"JX2.bad\"}", staff));
    var scan = send("POST", PICKUPS + "/scans", "{\"code\":\"JX2.good\"}", staff);
    assertEquals(201, scan.statusCode(), scan.body());
    var scanView = JSON.readTree(scan.body());
    assertEquals("QR", scanView.get("method").asString());
    assertEquals(2, scanView.get("reservations").size());
    assertEquals("M-1", scanView.get("member").get("memberNumber").asString());
    var scanId = scanView.get("scanId").asString();

    assertError(404, "SCAN_NOT_FOUND",
        send("POST", PICKUPS + "/" + UUID.randomUUID() + "/deliveries", "{\"reservationId\":\"" + first + "\"}", staff));
    assertError(400, "INVALID_REQUEST", send("POST", PICKUPS + "/" + scanId + "/deliveries", "{}", staff));
    var delivered = send("POST", PICKUPS + "/" + scanId + "/deliveries", "{\"reservationId\":\"" + first + "\"}", staff);
    assertEquals(200, delivered.statusCode(), delivered.body());
    var done = JSON.readTree(delivered.body());
    assertEquals("DELIVERED", done.get("status").asString());
    assertEquals("QR", done.get("deliveryMethod").asString());
    assertEquals(actor.toString(), done.get("deliveredById").asString());
    assertEquals(1, DB.products.get(id).stock(), "delivery changes no stock");
    verify(points, times(2)).debit(any(), anyLong(), any(), any(), any());
    verify(points, never()).credit(any(), anyLong(), any(), any(), any());
    assertEquals(200, send("POST", PICKUPS + "/" + scanId + "/deliveries", "{\"reservationId\":\"" + first + "\"}", staff).statusCode(),
        "a retry of the same delivery is answered again");
    var again = JSON.readTree(send("POST", PICKUPS + "/scans", "{\"code\":\"CARD-1\"}", staff).body());
    assertEquals("CARD", again.get("method").asString());
    assertEquals(1, again.get("reservations").size());
    assertError(409, "REWARD_ALREADY_DELIVERED", send("POST", PICKUPS + "/" + again.get("scanId").asString() + "/deliveries",
        "{\"reservationId\":\"" + first + "\"}", staff));

    // Cancellation by administration only, with a reason; points and piece go back.
    String manager = token("ADMIN", "rewards.manage");
    assertError(400, "INVALID_REQUEST", send("POST", ADMIN + "/reservations/" + second + "/cancellation", "{}", manager));
    assertError(400, "INVALID_REQUEST", send("POST", ADMIN + "/reservations/" + second + "/cancellation", "{\"reason\":\"  \"}", manager));
    assertError(409, "REWARD_ALREADY_DELIVERED",
        send("POST", ADMIN + "/reservations/" + first + "/cancellation", "{\"reason\":\"x\"}", manager));
    var cancelled = send("POST", ADMIN + "/reservations/" + second + "/cancellation", "{\"reason\":\"  خطأ في الحجز \"}", manager);
    assertEquals(200, cancelled.statusCode(), cancelled.body());
    var gone = JSON.readTree(cancelled.body());
    assertEquals("CANCELLED", gone.get("status").asString());
    assertEquals("خطأ في الحجز", gone.get("cancelReason").asString());
    var memberSees = JSON.readTree(send("GET", MEMBER + "?status=CANCELLED", null, holder).body()).get("items").get(0);
    assertEquals("خطأ في الحجز", memberSees.get("cancelReason").asString(), "the member reads the reason");
    assertTrue(JSON.readTree(send("GET", MEMBER + "?status=DELIVERED", null, holder).body()).get("items").get(0)
        .get("cancelReason") == null || JSON.readTree(send("GET", MEMBER + "?status=DELIVERED", null, holder).body())
        .get("items").get(0).get("cancelReason").isNull(), "no reason for another state");
    assertEquals(actor.toString(), gone.get("cancelledById").asString());
    assertEquals(2, DB.products.get(id).stock());
    verify(points).credit(eq(actor), eq(500L), eq("REWARD_CANCELLED"), eq(UUID.fromString(second)), any());
    assertError(404, "REWARD_RESERVATION_NOT_FOUND",
        send("POST", ADMIN + "/reservations/" + UUID.randomUUID() + "/cancellation", "{\"reason\":\"x\"}", manager));
    assertEquals(2, DB.audits.stream().filter(a -> a.action().startsWith("RESERVATION_")).count());
    assertEquals(0, JSON.readTree(send("GET", MEMBER + "?status=READY", null, holder).body()).get("total").asInt());
  }

  @Test
  void aFamilyAccountsCodeIsRefusedAtHandOver() throws Exception {
    var family = new ScannedMember(actor, cardId, "M-1", "****1234", true, true, UUID.randomUUID());
    when(scans.consumeQr(eq("JX2.family"), any())).thenReturn(Optional.of(family));
    assertError(403, "REWARD_FAMILY_CODE_NOT_ALLOWED",
        send("POST", PICKUPS + "/scans", "{\"code\":\"JX2.family\"}", token("ADMIN", "rewards.handover")));
    assertTrue(DB.scans.isEmpty());
  }
}
