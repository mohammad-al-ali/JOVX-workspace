package com.jovx.api.acceptance;

import com.jovx.api.ads.model.PointsBannerModels.Audience;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.ads.model.AdModels.*;
import com.jovx.api.ads.repository.AdsRepository;
import com.jovx.api.catalog.service.ProductDirectoryService;
import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import com.jovx.api.partners.api.PartnerLookup.PartnerRef;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.service.PartnerLookupService;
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
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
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
 * The ad routes over real HTTP: security filter chain, JWT decoder, method security, bean validation, the real
 * services and error mapping, with local image storage. Without a database: the ad repository is an in-memory stand-in
 * (its SQL is covered by AdsPostgresTest, which needs PostgreSQL), as are the session lookup and the partner lookups.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class AdsHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String PUBLIC = "/api/v1/public/ads", EVENTS = "/api/v1/public/ads/events";
  static final String ADMIN = "/api/v1/admin/ads";
  static final JsonMapper JSON = JsonMapper.builder().build();
  @TempDir static Path images;
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean AdsRepository repository;
  @MockitoBean PartnerLookupService partners;
  @MockitoBean ProductDirectoryService products;
  @MockitoBean PendingDeletionRepository pendingDeletions;
  @TestBean(name = "adsTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final UUID partner = UUID.randomUUID();
  final Map<UUID, Campaign> campaigns = new ConcurrentHashMap<>();
  final Map<Placement, Boolean> enabled = new EnumMap<>(Placement.class);
  final Set<UUID> receipts = ConcurrentHashMap.newKeySet();
  final Map<Placement, Audience> audiences = new EnumMap<>(Placement.class);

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
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/ads_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-ads-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/ads_http_only");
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

  Campaign with(Campaign c, String image, CampaignStatus status, Instant now) {
    return new Campaign(c.id(), c.requestId(), c.title(), c.subtitle(), image, c.destinationType(), c.destinationId(),
        c.startsAt(), c.endsAt(), c.priority(), status, c.placements(), c.createdBy(), c.createdAt(), now);
  }

  /** The ad tables in memory, with the same in-force filter as the SQL. */
  @BeforeEach
  void anInMemoryAdStore() {
    for (var p : Placement.values()) enabled.put(p, true);
    when(repository.placements(any())).thenAnswer(i -> Arrays.stream(Placement.values())
        .map(p -> new PlacementState(p, enabled.get(p), audiences.getOrDefault(p, Audience.ALL),
            Instant.parse("2026-12-04T00:00:00Z"), 0)).toList());
    when(repository.lockPlacement(any())).thenAnswer(i -> Optional.of(enabled.get(i.<Placement>getArgument(0))));
    doAnswer(i -> enabled.put(i.getArgument(0), i.getArgument(1))).when(repository).setPlacement(any(), anyBoolean(), any(), any());
    when(repository.audience(any())).thenAnswer(i -> Optional.ofNullable(audiences.get(i.<Placement>getArgument(0))));
    doAnswer(i -> audiences.put(i.getArgument(0), i.getArgument(1))).when(repository).setAudience(any(), any(), any(), any());
    doAnswer(i -> campaigns.put(i.<Campaign>getArgument(0).id(), i.getArgument(0))).when(repository).insert(any());
    when(repository.campaign(any())).thenAnswer(i -> Optional.ofNullable(campaigns.get(i.<UUID>getArgument(0))));
    when(repository.lock(any())).thenAnswer(i -> Optional.ofNullable(campaigns.get(i.<UUID>getArgument(0))));
    when(repository.byRequest(any())).thenAnswer(i -> campaigns.values().stream()
        .filter(c -> c.requestId().equals(i.getArgument(0))).findFirst());
    doAnswer(i -> {
      UUID id = i.getArgument(0);
      CampaignDraft d = i.getArgument(1);
      var c = campaigns.get(id);
      campaigns.put(id, new Campaign(id, c.requestId(), d.title(), d.subtitle(), c.imageKey(), d.destinationType(),
          d.destinationId(), d.startsAt(), d.endsAt(), d.priority(), c.status(), d.placements(), c.createdBy(),
          c.createdAt(), i.getArgument(2)));
      return null;
    }).when(repository).update(any(), any(), any());
    doAnswer(i -> {
      var c = campaigns.get(i.<UUID>getArgument(0));
      campaigns.put(c.id(), with(c, c.imageKey(), i.getArgument(1), i.getArgument(2)));
      return null;
    }).when(repository).setStatus(any(), any(), any());
    doAnswer(i -> {
      var c = campaigns.get(i.<UUID>getArgument(0));
      campaigns.put(c.id(), with(c, i.getArgument(1), c.status(), i.getArgument(2)));
      return null;
    }).when(repository).setImage(any(), any(), any());
    when(repository.page(any(), any(), anyInt(), anyInt())).thenAnswer(i -> {
      CampaignStatus status = i.getArgument(0);
      Placement placement = i.getArgument(1);
      var all = campaigns.values().stream()
          .filter(c -> status == null || c.status() == status)
          .filter(c -> placement == null || c.placements().contains(placement))
          .sorted(Comparator.comparing(Campaign::createdAt).reversed().thenComparing(Campaign::id)).toList();
      return new CampaignPage(all.stream().skip(i.<Integer>getArgument(2)).limit(i.<Integer>getArgument(3)).toList(),
          all.size());
    });
    when(repository.inForce(any(), any())).thenAnswer(i -> {
      Placement p = i.getArgument(0);
      Instant now = i.getArgument(1);
      if (!enabled.get(p)) return List.of();
      return campaigns.values().stream().filter(c -> c.placements().contains(p))
          .filter(c -> c.status() == CampaignStatus.ACTIVE && c.imageKey() != null)
          .filter(c -> !c.startsAt().isAfter(now) && c.endsAt().isAfter(now)).toList();
    });
    when(repository.recordReceipt(any(), any())).thenAnswer(i -> receipts.add(i.getArgument(0)));
    when(partners.byId(partner)).thenReturn(Optional.of(
        new PartnerRef(partner, "ACTIVE", "متجر", BigDecimal.TEN, PartnerTier.REGULAR, null)));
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
    ImageIO.write(new java.awt.image.BufferedImage(60, 20, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  static void assertError(int status, String code, HttpResponse<String> response) {
    assertEquals(status, response.statusCode(), response.body());
    assertEquals("{\"code\":\"" + code + "\",\"status\":" + status + "}", response.body());
  }

  static String campaignBody(UUID requestId, String placements, int priority, String destination) {
    var start = Instant.now().minusSeconds(60);
    var end = Instant.now().plus(Duration.ofDays(30));
    return "{\"requestId\":\"" + requestId + "\",\"title\":\"عرض الشتاء\",\"subtitle\":\"خصم 20%\","
        + destination + ",\"placements\":" + placements + ",\"startsAt\":\"" + start + "\",\"endsAt\":\"" + end
        + "\",\"priority\":" + priority + "}";
  }

  static String none() {
    return "\"destinationType\":\"NONE\",\"destinationId\":null";
  }

  /** Creates a campaign and gives it an image, so it is in force. */
  UUID liveCampaign(String access, String placements, int priority, String destination) throws Exception {
    var created = send("POST", ADMIN + "/campaigns", campaignBody(UUID.randomUUID(), placements, priority, destination),
        access);
    assertEquals(201, created.statusCode(), created.body());
    var id = UUID.fromString(JSON.readTree(created.body()).get("id").asString());
    var image = upload(ADMIN + "/campaigns/" + id + "/image", access, png());
    assertEquals(200, image.statusCode(), image.body());
    return id;
  }

  // ---- public ----

  @Test
  void guestsReadAPlaceInPriorityOrderAndAnEmptyListWhenItIsOff() throws Exception {
    String access = token("SUPER_ADMIN");
    var low = liveCampaign(access, "[\"HOME_TOP\",\"STORE_TOP\"]", 10, none());
    var high = liveCampaign(access, "[\"HOME_TOP\"]", 90,
        "\"destinationType\":\"PARTNER\",\"destinationId\":\"" + partner + "\"");
    var store = UUID.randomUUID();
    when(partners.listedStores()).thenReturn(List.of(new com.jovx.api.partners.api.PartnerLookup.ListedStore(store,
        partner, "متجر", UUID.randomUUID(), "دمشق", BigDecimal.TEN, PartnerTier.REGULAR)));

    var response = send("GET", PUBLIC + "?placement=HOME_TOP", null, null);
    assertEquals(200, response.statusCode(), response.body());
    JsonNode items = JSON.readTree(response.body()).get("items");
    assertEquals(2, items.size());
    assertEquals(high.toString(), items.get(0).get("id").asString());
    assertEquals("PARTNER", items.get(0).get("destinationType").asString());
    assertEquals(store.toString(), items.get(0).get("destinationId").asString());
    assertEquals(store.toString(), items.get(0).get("storeId").asString());
    assertFalse(response.body().contains(partner.toString()), "partner ids are not public");
    var second = items.get(1);
    assertEquals(low.toString(), second.get("id").asString());
    assertEquals("HOME_TOP", second.get("placement").asString());
    assertEquals("عرض الشتاء", second.get("title").asString());
    assertEquals("خصم 20%", second.get("subtitle").asString());
    assertTrue(second.get("destinationId").isNull());
    assertTrue(second.get("storeId").isNull());
    String imageUrl = second.get("imageUrl").asString();
    assertTrue(imageUrl.startsWith("/api/v1/public/images/ads/" + low + "/"), imageUrl);
    var picture = send("GET", imageUrl, null, null);
    assertEquals(200, picture.statusCode());
    assertEquals("image/jpeg", picture.headers().firstValue("Content-Type").orElse(""));

    assertEquals(1, JSON.readTree(send("GET", PUBLIC + "?placement=STORE_TOP", null, null).body()).get("items").size());
    assertEquals("{\"items\":[]}", send("GET", PUBLIC + "?placement=PARTNERS_LIST", null, null).body());
    enabled.put(Placement.HOME_TOP, false);
    assertEquals("{\"items\":[]}", send("GET", PUBLIC + "?placement=HOME_TOP", null, null).body());
  }

  @Test
  void anUnknownPlaceIsRefusedAndOnlyReadingAndCountingArePublic() throws Exception {
    assertError(400, "INVALID_PLACEMENT", send("GET", PUBLIC + "?placement=CITY_TOP", null, null));
    assertError(400, "INVALID_PLACEMENT", send("GET", PUBLIC, null, null));
    for (String method : List.of("POST", "PUT", "DELETE"))
      assertEquals(401, send(method, PUBLIC, "{}", null).statusCode(), method);
    assertEquals(401, send("GET", EVENTS, null, null).statusCode());
    assertEquals(401, send("GET", "/api/v1/public/ads/placements", null, null).statusCode());
    assertEquals(404, send("GET", "/api/v1/public/images/ads/" + UUID.randomUUID() + "/" + UUID.randomUUID() + ".jpg",
        null, null).statusCode());
    assertEquals(401, send("GET", "/api/v1/public/images/ads/x/y/z.jpg", null, null).statusCode());
    verifyNoInteractions(repository);
  }

  @Test
  void eventsAreCountedOncePerEventIdAndOnlyForCampaignsInForce() throws Exception {
    var id = liveCampaign(token("SUPER_ADMIN"), "[\"HOME_TOP\"]", 50, none());
    var eventId = UUID.randomUUID();
    String view = "{\"eventId\":\"" + eventId + "\",\"campaignId\":\"" + id + "\",\"placement\":\"HOME_TOP\",\"type\":\"VIEW\"}";
    assertEquals(204, send("POST", EVENTS, view, null).statusCode());
    assertEquals(204, send("POST", EVENTS, view, null).statusCode(), "a retry is accepted");
    var today = LocalDate.now(ZoneId.of("Asia/Damascus"));
    verify(repository, times(1)).count(eq(id), eq(Placement.HOME_TOP), any(), eq(EventType.VIEW));
    verify(repository).count(id, Placement.HOME_TOP, today, EventType.VIEW);

    assertError(404, "AD_NOT_IN_FORCE", send("POST", EVENTS, view.replace(eventId.toString(), UUID.randomUUID().toString())
        .replace("HOME_TOP", "STORE_TOP"), null));
    assertError(404, "AD_NOT_IN_FORCE", send("POST", EVENTS, view.replace(id.toString(), UUID.randomUUID().toString()), null));
    assertError(400, "INVALID_AD_EVENT", send("POST", EVENTS, view.replace("VIEW", "SHARE"), null));
    assertError(400, "INVALID_PLACEMENT", send("POST", EVENTS, view.replace("HOME_TOP", "SIDEBAR"), null));
    for (String bad : List.of("{}", view.replace("\"" + eventId + "\"", "\"not-a-uuid\""),
        view.replace("}", ",\"memberId\":\"x\"}"), "not json"))
      assertError(400, "INVALID_REQUEST", send("POST", EVENTS, bad, null));

    when(limiter.reserve(any(), anyInt(), any())).thenReturn(17L);
    var limited = send("POST", EVENTS, view.replace(eventId.toString(), UUID.randomUUID().toString()).replace("VIEW", "CLICK"), null);
    assertError(429, "AD_EVENTS_RATE_LIMITED", limited);
    assertEquals("17", limited.headers().firstValue("Retry-After").orElse(""));
    verify(repository, never()).count(any(), any(), any(), eq(EventType.CLICK));
  }

  // ---- administration ----

  @Test
  void administrationRoutesNeedASessionAndTheAdsPermission() throws Exception {
    var id = UUID.randomUUID();
    var routes = List.of(
        new String[] {"GET", ADMIN + "/placements", null},
        new String[] {"PUT", ADMIN + "/placements/HOME_TOP", "{\"enabled\":false}"},
        new String[] {"GET", ADMIN + "/campaigns", null},
        new String[] {"POST", ADMIN + "/campaigns", campaignBody(UUID.randomUUID(), "[\"HOME_TOP\"]", 5, none())},
        new String[] {"GET", ADMIN + "/campaigns/" + id, null},
        new String[] {"PUT", ADMIN + "/campaigns/" + id,
            campaignBody(UUID.randomUUID(), "[\"HOME_TOP\"]", 5, none()).replaceFirst("\"requestId\":\"[^\"]+\",", "")},
        new String[] {"PUT", ADMIN + "/campaigns/" + id + "/status", "{\"status\":\"PAUSED\"}"},
        new String[] {"GET", ADMIN + "/campaigns/" + id + "/stats", null});
    for (var route : routes) assertEquals(401, send(route[0], route[1], route[2], null).statusCode(), route[1]);
    assertEquals(401, upload(ADMIN + "/campaigns/" + id + "/image", null, png()).statusCode());
    for (String access : List.of(token("MEMBER"), token("PARTNER"), token("ADMIN"), token("ADMIN", "partner.tier.manage"),
        token("ADMIN_EMPLOYEE", "partner.create"))) {
      for (var route : routes) assertEquals(403, send(route[0], route[1], route[2], access).statusCode(), route[1]);
      assertEquals(403, upload(ADMIN + "/campaigns/" + id + "/image", access, png()).statusCode());
    }
    verifyNoInteractions(repository);
  }

  @Test
  void thePointsPlaceIsForMembersAndAdministrationChoosesWhichOfThem() throws Exception {
    String member = "/api/v1/member/ads/points";
    assertEquals(401, send("GET", member, null, null).statusCode());
    assertEquals(403, send("GET", member, null, token("PARTNER")).statusCode());
    assertEquals(200, send("GET", member, null, token("MEMBER")).statusCode());
    assertEquals(200, send("GET", member, null, token("FAMILY_MEMBER")).statusCode());
    var set = send("PUT", ADMIN + "/placements/POINTS_TOP", "{\"enabled\":true,\"audience\":\"HOLDER\"}",
        token("ADMIN", "ads.manage"));
    assertEquals(200, set.statusCode(), set.body());
    assertEquals("HOLDER", JSON.readTree(set.body()).get("audience").asString());
    var refused = send("PUT", ADMIN + "/placements/HOME_TOP", "{\"enabled\":true,\"audience\":\"HOLDER\"}",
        token("ADMIN", "ads.manage"));
    assertEquals(400, refused.statusCode(), refused.body());
    assertEquals("INVALID_AD_AUDIENCE", JSON.readTree(refused.body()).get("code").asString());
  }

  @Test
  void aGrantedAdminSwitchesPlacesAndTheServiceRechecksThePermission() throws Exception {
    String access = token("ADMIN", "ads.manage");
    var list = send("GET", ADMIN + "/placements", null, access);
    assertEquals(200, list.statusCode(), list.body());
    assertEquals(4, JSON.readTree(list.body()).size());
    var off = send("PUT", ADMIN + "/placements/STORE_TOP", "{\"enabled\":false}", access);
    assertEquals(200, off.statusCode(), off.body());
    assertTrue(off.body().contains("\"code\":\"STORE_TOP\",\"enabled\":false"), off.body());
    assertEquals(200, send("PUT", ADMIN + "/placements/STORE_TOP", "{\"enabled\":false}", access).statusCode());
    verify(repository, times(1)).audit(isNull(), eq(Placement.STORE_TOP), eq(actor), eq("PLACEMENT_DISABLED"), any());
    assertError(400, "INVALID_PLACEMENT", send("PUT", ADMIN + "/placements/CITY", "{\"enabled\":true}", access));
    assertError(400, "INVALID_REQUEST", send("PUT", ADMIN + "/placements/HOME_TOP", "{}", access));
    verify(sessions, atLeast(3)).require(eq(actor), any(), eq("ads.manage"));
  }

  @Test
  void aSuperAdminCreatesEditsPausesResumesArchivesAndReadsCounts() throws Exception {
    String access = token("SUPER_ADMIN");
    var requestId = UUID.randomUUID();
    String body = campaignBody(requestId, "[\"HOME_TOP\",\"PARTNERS_LIST\"]", 40, none());
    var created = send("POST", ADMIN + "/campaigns", body, access);
    assertEquals(201, created.statusCode(), created.body());
    var view = JSON.readTree(created.body());
    var id = view.get("id").asString();
    assertEquals("ACTIVE", view.get("status").asString());
    assertFalse(view.get("inForce").asBoolean());
    assertTrue(view.get("imageUrl").isNull());
    assertEquals(id, JSON.readTree(send("POST", ADMIN + "/campaigns", body, access).body()).get("id").asString(),
        "a retried creation returns the same campaign");
    verify(repository, times(1)).insert(any());

    assertError(400, "INVALID_AD_TITLE", send("POST", ADMIN + "/campaigns",
        campaignBody(UUID.randomUUID(), "[\"HOME_TOP\"]", 5, none()).replace("عرض الشتاء", "a\\nb"), access));
    assertError(400, "INVALID_PLACEMENT", send("POST", ADMIN + "/campaigns",
        campaignBody(UUID.randomUUID(), "[\"SIDEBAR\"]", 5, none()), access));
    assertError(400, "AD_DESTINATION_NOT_FOUND", send("POST", ADMIN + "/campaigns",
        campaignBody(UUID.randomUUID(), "[\"HOME_TOP\"]", 5,
            "\"destinationType\":\"PRODUCT\",\"destinationId\":\"" + UUID.randomUUID() + "\""), access));
    for (String bad : List.of(campaignBody(UUID.randomUUID(), "[\"HOME_TOP\"]", 0, none()),
        campaignBody(UUID.randomUUID(), "[\"HOME_TOP\"]", 101, none()),
        campaignBody(UUID.randomUUID(), "[]", 5, none()),
        campaignBody(UUID.randomUUID(), "[\"HOME_TOP\"]", 5, none()).replace("\"requestId\"", "\"request\""),
        "{\"title\":\"x\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", ADMIN + "/campaigns", bad, access));

    var image = upload(ADMIN + "/campaigns/" + id + "/image", access, png());
    assertEquals(200, image.statusCode(), image.body());
    assertTrue(JSON.readTree(image.body()).get("inForce").asBoolean());
    assertError(400, "IMAGE_TYPE_NOT_ALLOWED", upload(ADMIN + "/campaigns/" + id + "/image", access,
        "<html>".getBytes(StandardCharsets.US_ASCII)));

    var edited = send("PUT", ADMIN + "/campaigns/" + id,
        campaignBody(UUID.randomUUID(), "[\"STORE_TOP\"]", 7, none()).replaceFirst("\"requestId\":\"[^\"]+\",", ""), access);
    assertEquals(200, edited.statusCode(), edited.body());
    assertEquals("[\"STORE_TOP\"]", JSON.readTree(edited.body()).get("placements").toString());
    assertEquals(7, JSON.readTree(edited.body()).get("priority").asInt());

    var paused = send("PUT", ADMIN + "/campaigns/" + id + "/status", "{\"status\":\"PAUSED\"}", access);
    assertEquals("PAUSED", JSON.readTree(paused.body()).get("status").asString());
    assertEquals("{\"items\":[]}", send("GET", PUBLIC + "?placement=STORE_TOP", null, null).body());
    var resumed = send("PUT", ADMIN + "/campaigns/" + id + "/status", "{\"status\":\"ACTIVE\"}", access);
    assertTrue(JSON.readTree(resumed.body()).get("inForce").asBoolean());
    assertEquals(1, JSON.readTree(send("GET", PUBLIC + "?placement=STORE_TOP", null, null).body()).get("items").size());

    var page = JSON.readTree(send("GET", ADMIN + "/campaigns?status=ACTIVE&placement=STORE_TOP", null, access).body());
    assertEquals(1, page.get("total").asInt());
    assertEquals(id, page.get("items").get(0).get("id").asString());
    assertEquals(0, JSON.readTree(send("GET", ADMIN + "/campaigns?status=PAUSED", null, access).body()).get("total").asInt());
    assertError(400, "INVALID_AD_STATUS", send("GET", ADMIN + "/campaigns?status=OLD", null, access));
    assertError(400, "INVALID_QUERY", send("GET", ADMIN + "/campaigns?limit=101", null, access));
    assertEquals(id, JSON.readTree(send("GET", ADMIN + "/campaigns/" + id, null, access).body()).get("id").asString());
    assertError(404, "AD_CAMPAIGN_NOT_FOUND", send("GET", ADMIN + "/campaigns/" + UUID.randomUUID(), null, access));

    var today = LocalDate.now(ZoneId.of("Asia/Damascus"));
    when(repository.counts(UUID.fromString(id), today.minusDays(6), today)).thenReturn(List.of(
        new DailyCount(today, Placement.STORE_TOP, 12, 3), new DailyCount(today, Placement.HOME_TOP, 4, 0)));
    var stats = send("GET", ADMIN + "/campaigns/" + id + "/stats?from=" + today.minusDays(6) + "&to=" + today, null, access);
    assertEquals(200, stats.statusCode(), stats.body());
    var counts = JSON.readTree(stats.body());
    assertEquals(16, counts.get("views").asLong());
    assertEquals(3, counts.get("clicks").asLong());
    assertEquals(2, counts.get("placements").size());
    assertEquals(2, counts.get("days").size());
    assertError(400, "INVALID_DATE_RANGE", send("GET", ADMIN + "/campaigns/" + id + "/stats?from=2026-13-01", null, access));

    var archived = send("PUT", ADMIN + "/campaigns/" + id + "/status", "{\"status\":\"ARCHIVED\"}", access);
    assertEquals("ARCHIVED", JSON.readTree(archived.body()).get("status").asString());
    assertError(409, "AD_CAMPAIGN_ARCHIVED", send("PUT", ADMIN + "/campaigns/" + id + "/status", "{\"status\":\"ACTIVE\"}", access));
    assertError(409, "AD_CAMPAIGN_ARCHIVED", upload(ADMIN + "/campaigns/" + id + "/image", access, png()));
    assertError(400, "INVALID_AD_STATUS", send("PUT", ADMIN + "/campaigns/" + id + "/status", "{\"status\":\"GONE\"}", access));

    for (String action : List.of("CAMPAIGN_CREATED", "CAMPAIGN_IMAGE_CHANGED", "CAMPAIGN_UPDATED", "CAMPAIGN_PAUSED",
        "CAMPAIGN_RESUMED", "CAMPAIGN_ARCHIVED"))
      verify(repository).audit(eq(UUID.fromString(id)), isNull(), eq(actor), eq(action), any());
  }
}
