package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import com.jovx.api.partners.model.PartnerModels.DirectoryRow;
import com.jovx.api.partners.model.PartnerModels.StoreHours;
import com.jovx.api.partners.model.StoreCategories.*;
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
 * Store categories and the stores list's openNow filter over real HTTP: security filter chain, JWT decoder, method
 * security, bean validation, the real services and error mapping, with local image storage. Without a database: the
 * category and partner repositories are in-memory stand-ins (their SQL is covered by PartnerJourneyTest, which needs
 * PostgreSQL), as is the session lookup.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class StoreCategoryHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String ADMIN = "/api/v1/admin/store-categories", PUBLIC = "/api/v1/public/store-categories";
  static final String STORES = "/api/v1/public/stores";
  static final JsonMapper JSON = JsonMapper.builder().build();
  @TempDir static Path images;
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean StoreCategoryRepository repository;
  @MockitoBean PartnerRepository partners;
  @MockitoBean CatalogRepository catalog;
  @MockitoBean com.jovx.api.ratings.repository.RatingRepository ratings;
  @MockitoBean PendingDeletionRepository pendingDeletions;
  @TestBean(name = "partnerTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final Map<UUID, Category> table = new ConcurrentHashMap<>();
  /** Listed stores per category (what the public list counts). */
  final Map<UUID, Integer> listedStores = new ConcurrentHashMap<>();
  int nextOrder = 0;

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
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/store_category_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-store-categories-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/store_category_http_only");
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

  Category with(Category c, String name, Integer order, Boolean hidden, String icon) {
    return new Category(c.id(), name == null ? c.name() : name, order == null ? c.sortOrder() : order,
        hidden == null ? c.hidden() : hidden, icon == null ? c.iconKey() : icon, c.requestId());
  }

  CategoryWithCounts counted(Category c) {
    int n = listedStores.getOrDefault(c.id(), 0);
    return new CategoryWithCounts(c, n, n);
  }

  /** The category table in memory, with the same rules as the SQL (lower-case comparison stands in for jovx_ar_norm). */
  @BeforeEach
  void anInMemoryCategoryTable() {
    when(repository.all()).thenAnswer(i -> table.values().stream()
        .sorted(Comparator.comparingInt(Category::sortOrder).thenComparing(Category::id)).map(this::counted).toList());
    when(repository.withCounts(any())).thenAnswer(i ->
        Optional.ofNullable(table.get(i.<UUID>getArgument(0))).map(this::counted));
    when(repository.lock(any())).thenAnswer(i -> Optional.ofNullable(table.get(i.<UUID>getArgument(0))));
    when(repository.byRequest(any())).thenAnswer(i -> table.values().stream()
        .filter(c -> i.getArgument(0).equals(c.requestId())).findFirst());
    when(repository.sameName(any(), any())).thenAnswer(i -> table.values().stream()
        .filter(c -> !c.id().equals(i.getArgument(1)) && c.name().equalsIgnoreCase(i.getArgument(0))).findFirst());
    doAnswer(i -> table.put(i.getArgument(0), new Category(i.getArgument(0), i.getArgument(2), nextOrder += 10, false,
        null, i.getArgument(1)))).when(repository).insert(any(), any(), any());
    doAnswer(i -> table.put(i.getArgument(0), with(table.get(i.<UUID>getArgument(0)), i.getArgument(1), null, null,
        null))).when(repository).rename(any(), any());
    doAnswer(i -> table.put(i.getArgument(0), with(table.get(i.<UUID>getArgument(0)), null, null, i.getArgument(1),
        null))).when(repository).setHidden(any(), anyBoolean());
    doAnswer(i -> table.put(i.getArgument(0), with(table.get(i.<UUID>getArgument(0)), null, i.getArgument(1), null,
        null))).when(repository).setOrder(any(), anyInt());
    doAnswer(i -> table.put(i.getArgument(0), with(table.get(i.<UUID>getArgument(0)), null, null, null,
        i.getArgument(1)))).when(repository).setIcon(any(), any());
    doAnswer(i -> table.remove(i.<UUID>getArgument(0))).when(repository).delete(any());
    when(repository.hasStores(any())).thenAnswer(i -> listedStores.getOrDefault(i.<UUID>getArgument(0), 0) > 0);
    when(repository.listed()).thenAnswer(i -> table.values().stream()
        .filter(c -> !c.hidden() && listedStores.getOrDefault(c.id(), 0) > 0)
        .sorted(Comparator.comparingInt(Category::sortOrder).thenComparing(Category::id))
        .map(c -> new ListedCategory(c.id(), c.name(), c.iconKey(), listedStores.get(c.id()))).toList());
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

  static String create(UUID requestId, String name) {
    return "{\"requestId\":\"" + requestId + "\",\"name\":\"" + name + "\"}";
  }

  UUID created(String access, String name) throws Exception {
    var response = send("POST", ADMIN, create(UUID.randomUUID(), name), access);
    assertEquals(201, response.statusCode(), response.body());
    return UUID.fromString(JSON.readTree(response.body()).get("id").asString());
  }

  // ---- security ----

  @Test
  void administrationRoutesNeedASessionAndThePartnerCreatePermission() throws Exception {
    var id = UUID.randomUUID();
    var routes = List.of(
        new String[] {"GET", ADMIN, null},
        new String[] {"POST", ADMIN, create(UUID.randomUUID(), "مطاعم")},
        new String[] {"PUT", ADMIN + "/" + id, "{\"name\":\"مطاعم\"}"},
        new String[] {"PUT", ADMIN + "/" + id + "/visibility", "{\"hidden\":true}"},
        new String[] {"PUT", ADMIN + "/order", "{\"ids\":[]}"},
        new String[] {"DELETE", ADMIN + "/" + id, null});
    for (var route : routes) assertEquals(401, send(route[0], route[1], route[2], null).statusCode(), route[1]);
    assertEquals(401, upload(ADMIN + "/" + id + "/icon", null, png()).statusCode());
    for (String access : List.of(token("MEMBER"), token("PARTNER"), token("ADMIN"), token("ADMIN", "ads.manage"),
        token("ADMIN", "partner.tier.manage"))) {
      for (var route : routes) assertEquals(403, send(route[0], route[1], route[2], access).statusCode(), route[1]);
      assertEquals(403, upload(ADMIN + "/" + id + "/icon", access, png()).statusCode());
    }
    verifyNoInteractions(repository);
  }

  @Test
  void anAdminHoldingPartnerCreateManagesCategoriesAndTheServiceRechecksThePermission() throws Exception {
    String access = token("ADMIN", "partner.create");
    var id = created(access, "مطاعم");
    var list = send("GET", ADMIN, null, access);
    assertEquals(200, list.statusCode(), list.body());
    assertEquals(id.toString(), JSON.readTree(list.body()).get(0).get("id").asString());
    verify(sessions, atLeast(2)).require(eq(actor), any(), eq("partner.create"));
  }

  @Test
  void thePublicListAndTheIconsNeedNoTokenButNothingElseIsPublic() throws Exception {
    var response = send("GET", PUBLIC, null, null);
    assertEquals(200, response.statusCode(), response.body());
    assertEquals("{\"items\":[]}", response.body());
    assertEquals(404, send("GET", "/api/v1/public/images/store-categories/" + UUID.randomUUID() + "/"
        + UUID.randomUUID() + ".jpg", null, null).statusCode());
    for (String method : List.of("POST", "PUT", "DELETE"))
      assertEquals(401, send(method, PUBLIC, "{}", null).statusCode(), method);
    assertEquals(401, send("GET", PUBLIC + "/" + UUID.randomUUID(), null, null).statusCode());
    assertEquals(401, send("GET", "/api/v1/public/images/store-categories/x/y/z.jpg", null, null).statusCode());
    verifyNoInteractions(sessions);
  }

  // ---- administration ----

  @Test
  void aSuperAdminCreatesRenamesGivesAnIconReordersHidesAndDeletes() throws Exception {
    String access = token("SUPER_ADMIN");
    var requestId = UUID.randomUUID();
    var first = send("POST", ADMIN, create(requestId, "  مطاعم  "), access);
    assertEquals(201, first.statusCode(), first.body());
    var view = JSON.readTree(first.body());
    var food = UUID.fromString(view.get("id").asString());
    assertEquals("مطاعم", view.get("name").asString());
    assertFalse(view.get("hidden").asBoolean());
    assertTrue(view.get("iconUrl").isNull());
    assertEquals(0, view.get("storeCount").asInt());
    assertEquals(food.toString(), JSON.readTree(send("POST", ADMIN, create(requestId, "أي اسم"), access).body())
        .get("id").asString(), "a retried creation returns the same category");
    verify(repository, times(1)).insert(any(), any(), any());

    assertError(409, "CATEGORY_NAME_TAKEN", send("POST", ADMIN, create(UUID.randomUUID(), "مطاعم"), access));
    assertError(400, "INVALID_CATEGORY_NAME", send("POST", ADMIN, create(UUID.randomUUID(), "x".repeat(61)), access));
    assertError(400, "INVALID_CATEGORY_NAME", send("POST", ADMIN, create(UUID.randomUUID(), "سطر\\nثان"), access));
    for (String bad : List.of("{\"name\":\"x\"}", "{\"requestId\":\"" + UUID.randomUUID() + "\"}", "not json"))
      assertError(400, "INVALID_REQUEST", send("POST", ADMIN, bad, access));

    var clothes = created(access, "ملابس");
    var renamed = send("PUT", ADMIN + "/" + clothes, "{\"name\":\"ألبسة\"}", access);
    assertEquals(200, renamed.statusCode(), renamed.body());
    assertEquals("ألبسة", JSON.readTree(renamed.body()).get("name").asString());
    assertError(409, "CATEGORY_NAME_TAKEN", send("PUT", ADMIN + "/" + clothes, "{\"name\":\"مطاعم\"}", access));
    assertError(404, "CATEGORY_NOT_FOUND", send("PUT", ADMIN + "/" + UUID.randomUUID(), "{\"name\":\"س\"}", access));

    var icon = upload(ADMIN + "/" + food + "/icon", access, png());
    assertEquals(200, icon.statusCode(), icon.body());
    String iconUrl = JSON.readTree(icon.body()).get("iconUrl").asString();
    assertTrue(iconUrl.startsWith("/api/v1/public/images/store-categories/" + food + "/"), iconUrl);
    var picture = send("GET", iconUrl, null, null);
    assertEquals(200, picture.statusCode());
    assertEquals("image/jpeg", picture.headers().firstValue("Content-Type").orElse(""));
    assertError(400, "IMAGE_TYPE_NOT_ALLOWED", upload(ADMIN + "/" + food + "/icon", access,
        "<html>".getBytes(StandardCharsets.US_ASCII)));
    assertError(404, "CATEGORY_NOT_FOUND", upload(ADMIN + "/" + UUID.randomUUID() + "/icon", access, png()));

    var reordered = send("PUT", ADMIN + "/order", "{\"ids\":[\"" + clothes + "\",\"" + food + "\"]}", access);
    assertEquals(200, reordered.statusCode(), reordered.body());
    var ordered = JSON.readTree(reordered.body());
    assertEquals(clothes.toString(), ordered.get(0).get("id").asString());
    assertEquals(10, ordered.get(0).get("sortOrder").asInt());
    assertEquals(20, ordered.get(1).get("sortOrder").asInt());
    assertError(400, "INVALID_ORDER", send("PUT", ADMIN + "/order", "{\"ids\":[\"" + clothes + "\"]}", access));
    assertError(400, "INVALID_ORDER", send("PUT", ADMIN + "/order",
        "{\"ids\":[\"" + clothes + "\",\"" + clothes + "\"]}", access));
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN + "/order", "{}", access));

    var hidden = send("PUT", ADMIN + "/" + food + "/visibility", "{\"hidden\":true}", access);
    assertTrue(JSON.readTree(hidden.body()).get("hidden").asBoolean());
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN + "/" + food + "/visibility", "{}", access));

    listedStores.put(food, 2);
    assertError(409, "CATEGORY_HAS_STORES", send("DELETE", ADMIN + "/" + food, null, access));
    assertEquals(204, send("DELETE", ADMIN + "/" + clothes, null, access).statusCode());
    assertError(404, "CATEGORY_NOT_FOUND", send("DELETE", ADMIN + "/" + clothes, null, access));
    assertEquals(1, JSON.readTree(send("GET", ADMIN, null, access).body()).size());

    for (String action : List.of("CATEGORY_CREATED", "CATEGORY_ICON_CHANGED", "CATEGORY_HIDDEN"))
      verify(repository).audit(eq(food), any(), isNull(), eq(actor), eq(action), any());
    verify(repository).audit(eq(clothes), eq("ألبسة"), eq("ملابس"), eq(actor), eq("CATEGORY_RENAMED"), any());
    verify(repository).audit(eq(clothes), eq("ألبسة"), isNull(), eq(actor), eq("CATEGORY_DELETED"), any());
    verify(repository).audit(isNull(), isNull(), isNull(), eq(actor), eq("CATEGORIES_REORDERED"), any());
  }

  @Test
  void thePublicListLeavesOutHiddenAndEmptyCategoriesAndKeepsTheAdministrationOrder() throws Exception {
    String access = token("SUPER_ADMIN");
    var food = created(access, "مطاعم");
    var clothes = created(access, "ملابس");
    var empty = created(access, "فارغ");
    var secret = created(access, "مخفي");
    listedStores.put(food, 3);
    listedStores.put(clothes, 1);
    listedStores.put(secret, 4);
    assertEquals(200, send("PUT", ADMIN + "/" + secret + "/visibility", "{\"hidden\":true}", access).statusCode());
    assertEquals(200, send("PUT", ADMIN + "/order", "{\"ids\":[\"" + clothes + "\",\"" + empty + "\",\"" + secret
        + "\",\"" + food + "\"]}", access).statusCode());

    var items = JSON.readTree(send("GET", PUBLIC, null, null).body()).get("items");
    assertEquals(2, items.size());
    assertEquals(clothes.toString(), items.get(0).get("id").asString());
    assertEquals(1, items.get(0).get("storeCount").asInt());
    assertEquals(food.toString(), items.get(1).get("id").asString());
    assertEquals(3, items.get(1).get("storeCount").asInt());
    assertFalse(items.get(0).has("hidden"));
  }

  @Test
  void theOlderReferenceRouteStillCreatesACategoryOrReturnsTheExistingOne() throws Exception {
    String access = token("SUPER_ADMIN");
    var made = send("POST", "/api/v1/reference-data/categories", "{\"name\":\"  أدوات   منزلية \"}", access);
    assertEquals(200, made.statusCode(), made.body());
    assertEquals("أدوات منزلية", JSON.readTree(made.body()).get("name").asString());
    var again = send("POST", "/api/v1/reference-data/categories", "{\"name\":\"أدوات منزلية\"}", access);
    assertEquals(JSON.readTree(made.body()).get("id"), JSON.readTree(again.body()).get("id"));
    var listed = JSON.readTree(send("GET", ADMIN, null, access).body());
    assertEquals(1, listed.size());
    assertFalse(listed.get(0).get("hidden").asBoolean());
    assertTrue(listed.get(0).get("iconUrl").isNull());
  }

  // ---- open now on the stores list ----

  static final UUID CITY = UUID.fromString("11111111-1111-4111-8111-111111111111");

  DirectoryRow row(String name, int partner) {
    return new DirectoryRow(UUID.randomUUID(), new UUID(1, partner), name, UUID.randomUUID(), "مطاعم", BigDecimal.TEN,
        null, null, null, null, CITY, "دمشق", "المزة", null, null, null, null, null);
  }

  static List<StoreHours> allWeek(String opens, String closes) {
    var days = new ArrayList<StoreHours>();
    for (int d = 1; d <= 7; d++) days.add(new StoreHours(d, false, LocalTime.parse(opens), LocalTime.parse(closes)));
    return days;
  }

  @Test
  void openNowFiltersTheStoresListAndAnyOtherValueIsRefused() throws Exception {
    var always = row("دائم", 1);
    var never = row("مغلق دائما", 2);
    var noHours = row("بلا ساعات", 3);
    when(partners.directoryRows(any(), any(), any(), any())).thenReturn(List.of(always, never, noHours));
    // 00:00-23:59 is open at every minute but the last; a closed week is never open.
    var closedWeek = new ArrayList<StoreHours>();
    for (int d = 1; d <= 7; d++) closedWeek.add(new StoreHours(d, true, null, null));
    var minute = LocalTime.now(ZoneId.of("Asia/Damascus"));
    var hours = minute.getHour() == 23 && minute.getMinute() == 59 ? allWeek("23:00", "22:00") : allWeek("00:00", "23:59");
    when(partners.hoursOf(any())).thenReturn(Map.of(always.id(), hours, never.id(), closedWeek));

    var open = JSON.readTree(send("GET", STORES + "?openNow=true", null, null).body());
    assertEquals(1, open.get("total").asInt());
    assertEquals(always.id().toString(), open.get("items").get(0).get("id").asString());
    assertEquals(3, JSON.readTree(send("GET", STORES + "?openNow=false", null, null).body()).get("total").asInt());
    assertEquals(3, JSON.readTree(send("GET", STORES, null, null).body()).get("total").asInt());
    for (String bad : List.of("yes", "1", "TRUE", "maybe"))
      assertError(400, "INVALID_QUERY", send("GET", STORES + "?openNow=" + bad, null, null));
  }
}
