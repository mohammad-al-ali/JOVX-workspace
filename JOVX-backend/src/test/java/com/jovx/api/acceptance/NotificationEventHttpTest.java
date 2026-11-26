package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.contains;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.model.NotificationModels.EventType;
import com.jovx.api.notifications.repository.NotificationRepository;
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
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The notification event route and the statistics over real HTTP: security filter chain, JWT decoder, method
 * security, bean validation, error mapping and JSON shapes. Without a database: the session service, the
 * repository and the transaction manager are stand-ins; PartnerJourneyTest covers the real ones.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class NotificationEventHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String STATS = "/api/v1/admin/notification-stats";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean NotificationRepository repository;
  @TestBean(name = "notificationTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID(), notification = UUID.randomUUID();
  final String path = "/api/v1/notifications/" + notification + "/events";
  final String opened = "{\"eventType\":\"OPENED\"}";

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/notification_events_http", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-events-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/notification_events_http");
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

  @Test
  void bothRoutesNeedASession() throws Exception {
    assertStatus(401, send("POST", path, opened, null));
    assertStatus(401, send("GET", STATS, null, null));
    verifyNoInteractions(repository);
  }

  @Test
  void onlyInboxRolesReportEvents() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE"))
      assertError(403, "FORBIDDEN", send("POST", path, opened, token(role, "notification.manage")));
    verifyNoInteractions(repository);
  }

  @Test
  void aMemberOrPartnerReportsEachTypeAndGetsNoBody() throws Exception {
    when(repository.holdOwned(actor, notification)).thenReturn(true);
    for (String role : List.of("MEMBER", "PARTNER")) {
      String access = token(role);
      for (EventType type : EventType.values()) {
        var response = send("POST", path, "{\"eventType\":\"" + type + "\",\"metadata\":null}", access);
        assertStatus(204, response);
        assertEquals("", response.body());
      }
      // The stored account and session are re-checked inside each transaction.
      verify(sessions, times(3)).requireRole(eq(actor), any(), eq(role));
    }
    for (EventType type : EventType.values())
      verify(repository, times(2)).recordEvent(eq(notification), eq(type), eq("{}"), any());
    verify(repository, never()).markRead(any(), any(), any());
  }

  @Test
  void anotherAccountsNotificationAndAnUnknownOneAnswerAlike() throws Exception {
    // The notification exists, for somebody else.
    when(repository.holdOwned(UUID.randomUUID(), notification)).thenReturn(true);
    String access = token("MEMBER");
    for (String target : List.of(path, "/api/v1/notifications/" + UUID.randomUUID() + "/events"))
      assertError(404, "NOTIFICATION_NOT_FOUND", send("POST", target, opened, access));
    verify(repository, never()).recordEvent(any(), any(), any(), any());
  }

  @Test
  @ExtendWith(OutputCaptureExtension.class)
  void invalidRequestsAnswerTheUniformErrorWithoutEchoOrLog(CapturedOutput output) throws Exception {
    when(repository.holdOwned(actor, notification)).thenReturn(true);
    String access = token("MEMBER");
    String secret = "private-value-4711";
    String start = "{\"eventType\":\"CLICKED\",\"metadata\":";
    for (String invalid : List.of("{}", "{", "not json", "{\"eventType\":null}", "{\"eventType\":\"CONVERTED\"}",
        "{\"eventType\":\"opened\"}", start + "\"" + secret + "\"}", start + "[\"" + secret + "\"]}",
        "{\"eventType\":\"CLICKED\",\"campaignId\":\"" + secret + "\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", path, invalid, access));
    var elevenKeys = new StringJoiner(",", "{", "}");
    for (int i = 0; i < 11; i++) elevenKeys.add("\"k" + i + "\":1");
    for (String metadata : List.of("{\"a\":{\"b\":\"" + secret + "\"}}", "{\"a\":[1]}", "{\"a\":null}", "{\"a\":1.5}",
        "{\"a\":99999999999999999999}", "{\"bad key\":\"" + secret + "\"}", "{\"a\":\"\\u0000" + secret + "\"}",
        "{\"a\":\"" + secret + "x".repeat(200) + "\"}", elevenKeys.toString()))
      assertError(400, "INVALID_EVENT_METADATA", send("POST", path, start + metadata + "}", access));
    verify(repository, never()).recordEvent(any(), any(), any(), any());

    String valid = start + "{\"source\":\"" + secret + "\",\"position\":2,\"cold\":true}}";
    assertStatus(204, send("POST", path, valid, access));
    verify(repository).recordEvent(eq(notification), eq(EventType.CLICKED), contains(secret), any());
    assertFalse(output.getAll().contains(secret), "metadata is never logged");
  }

  @Test
  void statisticsKeepTheirFieldsAndAddTheEventCounts() throws Exception {
    when(repository.outboxCounts(any())).thenReturn(Map.of("SENT", 2L, "FAILED", 1L));
    when(repository.eventCounts(any())).thenReturn(Map.of(EventType.OPENED, 2L, EventType.CLICKED, 1L));
    assertError(403, "FORBIDDEN", send("GET", STATS, null, token("MEMBER")));
    var response = send("GET", STATS, null, token("ADMIN", "notification.manage"));
    assertStatus(200, response);
    assertEquals("{\"sent\":2,\"pending\":0,\"skipped\":0,\"failed\":1,"
        + "\"events\":{\"opened\":2,\"clicked\":1,\"destinationOpened\":0}}", response.body());
  }
}
