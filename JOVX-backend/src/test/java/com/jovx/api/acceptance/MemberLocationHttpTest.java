package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.memberlocation.model.LocationAggregate.Area;
import com.jovx.api.memberlocation.model.LocationModels.SavedLocation;
import com.jovx.api.memberlocation.model.ReportSnapshot;
import com.jovx.api.memberlocation.repository.LocationReportRepository;
import com.jovx.api.memberlocation.repository.MemberLocationRepository;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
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
import java.time.temporal.ChronoUnit;
import java.util.*;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The saved-location routes over real HTTP: security filter chain, JWT decoder, method security, request
 * parsing, error mapping and JSON shapes. Without a database: the session service, the limiter, the
 * repositories and the transaction manager are stand-ins; PartnerJourneyTest covers the real ones.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
@ExtendWith(OutputCaptureExtension.class)
class MemberLocationHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String MEMBER = "/api/v1/member/location";
  static final String REPORT = "/api/v1/admin/reports/member-locations";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean MemberLocationRepository repository;
  @MockitoBean LocationReportRepository reports;
  @MockitoBean MembershipRepository memberships;
  @TestBean(name = "memberLocationTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final Instant now = Instant.now().truncatedTo(ChronoUnit.SECONDS);

  /** A transaction manager that only says a transaction is active, which the member lock insists on. */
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
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/location_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-location-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/location_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  @BeforeEach
  void aMember() {
    when(memberships.member(actor)).thenReturn(Optional.of(
        new Member(actor, "JVX-000001", UUID.randomUUID(), now.minusSeconds(60), now.plusSeconds(3600))));
  }

  String token(String role, String... permissions) throws Exception {
    var authorities = new ArrayList<>(List.of("ROLE_" + role));
    authorities.addAll(List.of(permissions));
    when(sessions.authorities(any())).thenReturn(List.copyOf(authorities));
    var issued = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(actor.toString())
        .claim("sid", UUID.randomUUID().toString()).claim("token_use", "access").claim("role", role)
        .jwtID(UUID.randomUUID().toString()).issueTime(Date.from(issued)).notBeforeTime(Date.from(issued))
        .expirationTime(Date.from(issued.plusSeconds(300))).build();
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

  /** Raw JSON values, so that a test can send what a number type cannot hold. */
  String body(String latitude, String longitude, String accuracy, Instant captured, String consent) {
    return "{\"latitude\":" + latitude + ",\"longitude\":" + longitude + ",\"accuracyMeters\":" + accuracy
        + ",\"capturedAt\":\"" + captured + "\",\"consent\":" + consent + "}";
  }

  String valid() {
    return body("33.513807", "36.276528", "12.5", now, "true");
  }

  List<HttpResponse<String>> memberCalls(String token) throws Exception {
    return List.of(send("GET", MEMBER, null, token), send("PUT", MEMBER, valid(), token),
        send("DELETE", MEMBER, null, token));
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    for (var response : memberCalls(null)) assertStatus(401, response);
    assertStatus(401, send("GET", REPORT, null, null));
    verifyNoInteractions(repository, reports, memberships, limiter);
  }

  @Test
  void onlyAMemberUsesTheMemberRoutes() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE")) {
      for (var response : memberCalls(token(role, "member.location.report"))) assertStatus(403, response);
    }
    verifyNoInteractions(repository, memberships, limiter);
  }

  @Test
  void theReportNeedsItsPermission() throws Exception {
    for (String role : List.of("MEMBER", "PARTNER", "ADMIN", "ADMIN_EMPLOYEE"))
      assertStatus(403, send("GET", REPORT, null, token(role, "member.manage", "support.manage")));
    verifyNoInteractions(repository, reports, memberships);
  }

  @Test
  void theMemberSavesReadsAndRemovesTheLocation() throws Exception {
    String access = token("MEMBER");
    var empty = send("GET", MEMBER, null, access);
    assertStatus(200, empty);
    assertEquals("{\"location\":null}", empty.body());
    assertEquals("no-store", empty.headers().firstValue("Cache-Control").orElse(""));

    var saved = send("PUT", MEMBER, valid(), access);
    assertStatus(200, saved);
    assertTrue(saved.body().startsWith(
        "{\"location\":{\"accuracyMeters\":13,\"capturedAt\":\"" + now + "\",\"savedAt\":\""), saved.body());
    assertNoPosition(saved);
    verify(repository).saveIfNewer(any());
    verify(limiter).reserve("member-location:" + actor, 10, Duration.ofHours(1));

    when(repository.find(actor)).thenReturn(Optional.of(new SavedLocation(13, now, now)));
    var read = send("GET", MEMBER, null, access);
    assertStatus(200, read);
    assertEquals("{\"location\":{\"accuracyMeters\":13,\"capturedAt\":\"" + now + "\",\"savedAt\":\"" + now + "\"}}",
        read.body());

    // A retry of the same capture, and an older one with other coordinates, write and reveal nothing.
    for (String again : List.of(valid(), body("1", "1", "5", now.minusSeconds(3600), "true"))) {
      var replayed = send("PUT", MEMBER, again, access);
      assertStatus(200, replayed);
      assertEquals(read.body(), replayed.body());
    }
    verify(repository).saveIfNewer(any());

    for (int i = 0; i < 2; i++) assertStatus(204, send("DELETE", MEMBER, null, access));
    verify(repository, times(2)).delete(actor);
    verify(repository, times(2)).recordWithdrawal(eq(actor), any());
    // The service re-checks the stored account and session inside each transaction.
    verify(sessions, times(7)).requireRole(eq(actor), any(), eq("MEMBER"));
    verify(limiter, times(5)).reserve("member-location-request:" + actor, 60, Duration.ofHours(1));
  }

  static void assertNoPosition(HttpResponse<String> response) {
    for (String fragment : List.of("latitude", "longitude", "33.5", "36.2"))
      assertFalse(response.body().contains(fragment), response.body());
  }

  @Test
  void consentMustBeTheJsonValueTrue() throws Exception {
    String access = token("MEMBER");
    for (String consent : List.of("\"true\"", "1", "\"yes\"", "0", "1.0", "[true]", "{}", "\"\""))
      assertError(400, "INVALID_REQUEST",
          send("PUT", MEMBER, body("33.5", "36.2", "5", now, consent), access));
    for (String consent : List.of("false", "null"))
      assertError(400, "LOCATION_CONSENT_REQUIRED",
          send("PUT", MEMBER, body("33.5", "36.2", "5", now, consent), access));
    verifyNoInteractions(repository);
  }

  @Test
  void anEarlierCaptureCannotUndoARemovalAndRemovalIsNeverLimited() throws Exception {
    String access = token("MEMBER");
    when(repository.withdrawnAt(actor)).thenReturn(Optional.of(now));
    assertError(409, "LOCATION_CAPTURE_BEFORE_WITHDRAWAL", send("PUT", MEMBER, valid(), access));

    when(limiter.reserve(any(), anyInt(), any())).thenReturn(60L);
    var limited = send("PUT", MEMBER, valid(), access);
    assertError(429, "RATE_LIMITED", limited);
    assertEquals("60", limited.headers().firstValue("Retry-After").orElse(""));
    assertStatus(204, send("DELETE", MEMBER, null, access));
    verify(repository).delete(actor);
    verify(repository, never()).saveIfNewer(any());
  }

  @Test
  void refusalsAnswerTheUniformErrorAndNeverRepeatACoordinate(CapturedOutput output) throws Exception {
    String access = token("MEMBER");
    for (String invalid : List.of("{}", "not json 33.987654",
        "{\"latitude\":33.987654,\"longitude\":36.987654,\"consent\":true}",
        body("null", "36.987654", "5", now, "true"),
        body("\"33.987654north\"", "36.987654", "5", now, "true"),
        body("33.987654", "36.987654", "5", now, "\"33.987654\""),
        "{\"latitude\":33.987654,\"altitude\":36.987654}",
        "{\"latitude\":33.987654,\"longitude\":36.987654,\"accuracyMeters\":5,\"capturedAt\":\"yesterday\","
            + "\"consent\":true}"))
      assertError(400, "INVALID_REQUEST", send("PUT", MEMBER, invalid, access));
    for (String consent : List.of("false", "null"))
      assertError(400, "LOCATION_CONSENT_REQUIRED",
          send("PUT", MEMBER, body("33.987654", "36.987654", "5", now, consent), access));
    for (String latitude : List.of("90.987654", "\"NaN\"", "\"Infinity\"", "1e400"))
      assertError(400, "LOCATION_COORDINATES_INVALID",
          send("PUT", MEMBER, body(latitude, "36.987654", "5", now, "true"), access));
    assertError(400, "LOCATION_COORDINATES_INVALID",
        send("PUT", MEMBER, body("33.987654", "180.987654", "5", now, "true"), access));
    for (String accuracy : List.of("0", "-3", "10001", "\"NaN\""))
      assertError(400, "LOCATION_ACCURACY_INVALID",
          send("PUT", MEMBER, body("33.987654", "36.987654", accuracy, now, "true"), access));
    assertError(400, "LOCATION_CAPTURE_STALE",
        send("PUT", MEMBER, body("33.987654", "36.987654", "5", now.minusSeconds(700), "true"), access));
    assertError(400, "LOCATION_CAPTURE_IN_FUTURE",
        send("PUT", MEMBER, body("33.987654", "36.987654", "5", now.plusSeconds(200), "true"), access));

    when(limiter.reserve(eq("member-location:" + actor), anyInt(), any())).thenReturn(1800L);
    var limited = send("PUT", MEMBER, body("33.987654", "36.987654", "5", now, "true"), access);
    assertError(429, "RATE_LIMITED", limited);
    assertEquals("1800", limited.headers().firstValue("Retry-After").orElse(""));

    when(memberships.member(actor)).thenReturn(Optional.empty());
    assertError(404, "MEMBER_NOT_FOUND", send("PUT", MEMBER, valid(), access));
    assertError(404, "MEMBER_NOT_FOUND", send("DELETE", MEMBER, null, access));

    verify(repository, never()).saveIfNewer(any());
    verify(repository, never()).delete(any());
    assertFalse(output.getAll().contains("987654"), "no coordinate in the log");
  }

  @Test
  void aSuperAdminOrAGrantedAdminReadsOnlyAggregates() throws Exception {
    var saved = new HashMap<UUID, Area>();
    for (int i = 0; i < 7; i++) saved.put(UUID.randomUUID(), new Area(335, 362));
    saved.put(UUID.randomUUID(), new Area(362, 371));
    when(repository.areas()).thenAnswer(call -> new HashMap<>(saved));
    when(memberships.currentCardHolders(any())).thenReturn(List.copyOf(saved.keySet()));
    var stored = new java.util.concurrent.atomic.AtomicReference<ReportSnapshot>();
    when(reports.latest()).thenAnswer(call -> Optional.ofNullable(stored.get()));
    doAnswer(call -> {
      stored.set(call.getArgument(0));
      return null;
    }).when(reports).replace(any());
    String first = null;
    for (String access : List.of(token("SUPER_ADMIN"), token("ADMIN", "member.location.report"))) {
      clearInvocations(sessions);
      // A would-be filter is ignored: the report is always the whole grid.
      var report = send("GET", REPORT + "?south=36.2&memberId=" + actor, null, access);
      assertStatus(200, report);
      assertTrue(report.body().startsWith("{\"generatedAt\":\""), report.body());
      assertTrue(report.body().endsWith("\"cellSizeDegrees\":0.1,\"minimumCellCount\":5,\"countGranularity\":5,"
          + "\"cells\":[{\"southLatitude\":33.5,\"westLongitude\":36.2,\"memberCount\":5}],"
          + "\"suppressedMemberCount\":0}"), report.body());
      for (var id : saved.keySet()) assertFalse(report.body().contains(id.toString()));
      verify(sessions).require(eq(actor), any(), eq("member.location.report"));
      // The same day answers the same snapshot, whatever members did meanwhile.
      if (first != null) assertEquals(first, report.body());
      first = report.body();
      saved.clear();
    }
    verify(reports).replace(any());
    verify(repository).areas();
  }
}
