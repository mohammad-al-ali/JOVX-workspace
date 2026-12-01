package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.model.OfflineCodes;
import com.jovx.api.membership.model.OfflineCodes.OfflineDevice;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.membership.repository.OfflineDeviceRepository;
import com.jovx.api.notifications.service.NotificationService;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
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
import java.util.regex.Pattern;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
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
 * The offline card code routes over real HTTP: security filter chain, JWT decoder, method security, bean
 * validation, error mapping and JSON shapes, for a card holder and for a family account. Without a database:
 * the session service, the repositories and the transaction manager are stand-ins; the secret is really
 * sealed and the answered secret really makes the code the stored row accepts.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class OfflineCodeHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String DEVICE = "/api/v1/member/offline-code/device";
  static final String CONTACT = DEVICE + "/contact";
  static final Instant NOW = Instant.now();
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean MembershipRepository memberships;
  @MockitoBean FamilyAccountRepository families;
  @MockitoBean OfflineDeviceRepository devices;
  @MockitoBean NotificationService notifications;
  @TestBean(name = "membershipTransactions", methodName = "noDatabaseTransactions") TransactionTemplate membershipTx;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final UUID holder = UUID.randomUUID();
  final UUID session = UUID.randomUUID();
  final UUID cardId = UUID.randomUUID();
  final String installation = UUID.randomUUID().toString();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/offline_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-offline-", ".pem");
    String body = Base64.getMimeEncoder(64, new byte[] {'\n'}).encodeToString(der);
    Files.writeString(file, "-----BEGIN " + label + "-----\n" + body + "\n-----END " + label + "-----\n");
    file.toFile().deleteOnExit();
    return file;
  }

  @DynamicPropertySource
  static void properties(DynamicPropertyRegistry r) throws Exception {
    Path publicKey = pem("PUBLIC KEY", KEYS.getPublic().getEncoded());
    Path privateKey = pem("PRIVATE KEY", KEYS.getPrivate().getEncoded());
    byte[] key = new byte[32];
    new SecureRandom().nextBytes(key);
    r.add("jovx.security.jwt.public-key", () -> publicKey.toUri().toString());
    r.add("jovx.security.jwt.private-key", () -> privateKey.toUri().toString());
    r.add("jovx.security.jwt.issuer", () -> ISSUER);
    r.add("jovx.security.jwt.audience", () -> "jovx-api");
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/offline_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
    r.add("jovx.membership.offline-code.secret-key", () -> Base64.getEncoder().encodeToString(key));
  }

  String token(String role) throws Exception {
    when(sessions.authorities(any())).thenReturn(List.of("ROLE_" + role));
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(actor.toString())
        .claim("sid", session.toString()).claim("token_use", "access").claim("role", role)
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

  String enrolBody() {
    return "{\"installationId\":\"" + installation + "\"}";
  }

  static String contactBody(String deviceId) {
    return "{\"deviceId\":\"" + deviceId + "\"}";
  }

  static String field(String json, String name) {
    var m = Pattern.compile("\"" + name + "\":\"?([^\",}]+)").matcher(json);
    assertTrue(m.find(), name + " in " + json);
    return m.group(1);
  }

  /** The card whose holder is {@code who}, with a term that ends in 30 days. */
  void aCardOf(UUID who) {
    var row = new Member(who, "JVX-000001", UUID.randomUUID(), NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(30)));
    when(memberships.member(who)).thenReturn(Optional.of(row));
    when(memberships.memberForUpdate(who)).thenReturn(Optional.of(row));
    var card = new Card(cardId, "CODE-1234", "batch", CardStatus.ASSIGNED, who, NOW, NOW, null);
    when(memberships.cardOf(who)).thenReturn(Optional.of(card));
    when(memberships.card(cardId)).thenReturn(Optional.of(card));
  }

  /** The row the enrolment stored, answered from then on like the table would. */
  OfflineDevice stored() {
    var row = ArgumentCaptor.forClass(OfflineDevice.class);
    verify(devices).replace(row.capture());
    when(devices.ofAccountForUpdate(actor)).thenReturn(Optional.of(row.getValue()));
    when(devices.byDeviceId(row.getValue().deviceId())).thenReturn(Optional.of(row.getValue()));
    when(devices.byDeviceIdForUpdate(row.getValue().deviceId())).thenReturn(Optional.of(row.getValue()));
    when(devices.contact(eq(actor), eq(row.getValue().deviceId()), any(), any())).thenReturn(true);
    return row.getValue();
  }

  @Test
  void everyRouteNeedsASessionOfAMemberOrAFamilyAccount() throws Exception {
    assertEquals(401, send("PUT", DEVICE, enrolBody(), null).statusCode());
    assertEquals(401, send("POST", CONTACT, contactBody("0011223344556677"), null).statusCode());
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE")) {
      String access = token(role);
      assertError(403, "FORBIDDEN", send("PUT", DEVICE, enrolBody(), access));
      assertError(403, "FORBIDDEN", send("POST", CONTACT, contactBody("0011223344556677"), access));
    }
    verifyNoInteractions(memberships, families, devices);
  }

  @Test
  void aMemberEnrolsThePhoneReportsAndThePhonesCodeIsTheOneTheServerAccepts() throws Exception {
    aCardOf(actor);
    String access = token("MEMBER");

    var enrolled = send("PUT", DEVICE, enrolBody(), access);
    assertEquals(200, enrolled.statusCode(), enrolled.body());
    String deviceId = field(enrolled.body(), "deviceId"), secret = field(enrolled.body(), "secret");
    assertTrue(deviceId.matches("[0-9a-f]{16}"), deviceId);
    assertEquals(32, Base64.getUrlDecoder().decode(secret).length);
    assertEquals("30", field(enrolled.body(), "stepSeconds"));
    Instant serverTime = Instant.parse(field(enrolled.body(), "serverTime"));
    assertTrue(Duration.between(serverTime, Instant.now()).abs().toSeconds() < 60);
    assertEquals(serverTime.plus(Duration.ofDays(7)), Instant.parse(field(enrolled.body(), "expiresAt")));
    // The service re-checks the stored account and session inside its transaction.
    verify(sessions).requireRole(actor, session, "MEMBER");
    verify(limiter).reserve("offline-device:" + actor + ":" + session, 10, Duration.ofHours(24));
    verify(notifications).notify(eq(actor), eq("OFFLINE_DEVICE_ENROLLED"), anyString(), anyString(), any(), any());

    var row = stored();
    assertEquals(actor, row.account());
    assertEquals(actor, row.holder());
    assertEquals(session, row.sessionId());
    assertEquals(cardId, row.cardId());
    assertFalse(row.secretCipher().contains(secret), "sealed, never the secret itself");
    assertFalse(row.installationDigest().contains(installation));

    var status = send("POST", CONTACT, contactBody(deviceId), access);
    assertEquals(200, status.statusCode(), status.body());
    assertTrue(status.body().startsWith("{\"deviceId\":\"" + deviceId + "\",\"stepSeconds\":30,\"serverTime\":\""),
        status.body());
    assertFalse(status.body().contains("secret"), "the secret is answered once");
    verify(devices).contact(eq(actor), eq(deviceId), any(), any());

    assertError(409, "OFFLINE_DEVICE_NOT_ENROLLED", send("POST", CONTACT, contactBody("ffffffffffffffff"), access));
  }

  @Test
  void aFamilyAccountEnrolsForTheHoldersCard() throws Exception {
    aCardOf(holder);
    when(families.currentHolder(actor)).thenReturn(Optional.of(holder));
    String access = token("FAMILY_MEMBER");

    var enrolled = send("PUT", DEVICE, enrolBody(), access);
    assertEquals(200, enrolled.statusCode(), enrolled.body());
    verify(sessions).requireRole(actor, session, "FAMILY_MEMBER");
    var row = stored();
    assertEquals(actor, row.account());
    assertEquals(holder, row.holder());
    assertEquals(cardId, row.cardId());
    verify(notifications).notify(eq(actor), eq("OFFLINE_DEVICE_ENROLLED"), anyString(), anyString(), any(), any());
    assertEquals(200, send("POST", CONTACT, contactBody(row.deviceId()), access).statusCode());

    // Removed by the holder: nothing is enrolled or renewed for it any more.
    when(families.currentHolder(actor)).thenReturn(Optional.empty());
    assertError(404, "MEMBER_NOT_FOUND", send("PUT", DEVICE, enrolBody(), access));
    assertError(404, "MEMBER_NOT_FOUND", send("POST", CONTACT, contactBody(row.deviceId()), access));
  }

  @Test
  void malformedInputIsRefusedBeforeAnythingIsStored() throws Exception {
    aCardOf(actor);
    String access = token("MEMBER");
    for (String invalid : List.of("{}", "not json", "{\"installationId\":null}", "{\"installationId\":\"phone\"}",
        "{\"installationId\":\"" + installation + "\",\"secret\":\"mine\"}"))
      assertError(400, "INVALID_REQUEST", send("PUT", DEVICE, invalid, access));
    for (String invalid : List.of("{}", contactBody("0011"), contactBody("0011223344556677aa"),
        contactBody("0011223344GG6677"), contactBody("0011223344AA6677"), "{\"deviceId\":null}"))
      assertError(400, "INVALID_REQUEST", send("POST", CONTACT, invalid, access));
    verifyNoInteractions(devices);
  }

  @Test
  void refusedCommandsAnswerTheUniformError() throws Exception {
    String access = token("MEMBER");
    assertError(404, "MEMBER_NOT_FOUND", send("PUT", DEVICE, enrolBody(), access));

    var ended = new Member(actor, "JVX-000001", UUID.randomUUID(), NOW.minus(Duration.ofDays(30)), NOW.minusSeconds(1));
    when(memberships.memberForUpdate(actor)).thenReturn(Optional.of(ended));
    assertError(409, "MEMBERSHIP_EXPIRED", send("PUT", DEVICE, enrolBody(), access));

    aCardOf(actor);
    when(memberships.cardOf(actor)).thenReturn(Optional.of(
        new Card(cardId, "CODE-1234", "batch", CardStatus.SUSPENDED, actor, NOW, NOW, NOW)));
    assertError(409, "CARD_NOT_ACTIVE", send("PUT", DEVICE, enrolBody(), access));
    assertError(409, "CARD_NOT_ACTIVE", send("POST", CONTACT, contactBody("0011223344556677"), access));

    aCardOf(actor);
    assertError(409, "OFFLINE_DEVICE_NOT_ENROLLED", send("POST", CONTACT, contactBody("0011223344556677"), access));

    when(limiter.reserve(anyString(), anyInt(), any())).thenReturn(600L);
    var limited = send("PUT", DEVICE, enrolBody(), access);
    assertError(429, "RATE_LIMITED", limited);
    assertEquals("600", limited.headers().firstValue("Retry-After").orElse(""));
    when(limiter.reserve(anyString(), anyInt(), any())).thenReturn(0L);

    doThrow(new AuthFailure(401, "INVALID_CREDENTIALS")).when(sessions).requireRole(any(), any(), any());
    assertError(401, "INVALID_CREDENTIALS", send("PUT", DEVICE, enrolBody(), access));
    verify(devices, never()).replace(any());
    verifyNoInteractions(notifications);
  }

  @Test
  void theAnsweredSecretAndDeviceIdMakeAWellFormedCodeOfTheStoredPhone() throws Exception {
    aCardOf(actor);
    var enrolled = send("PUT", DEVICE, enrolBody(), token("MEMBER"));
    assertEquals(200, enrolled.statusCode(), enrolled.body());
    String code = OfflineCodes.code(Base64.getUrlDecoder().decode(field(enrolled.body(), "secret")),
        field(enrolled.body(), "deviceId"), OfflineCodes.step(Instant.now(), Duration.ofSeconds(30)));
    assertEquals(42, code.length());
    assertTrue(code.startsWith("JX3."));
    assertEquals(stored().deviceId(), OfflineCodes.parse(code).orElseThrow().deviceId());
  }
}
