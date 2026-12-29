package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

import com.jovx.api.notifications.model.NotificationModels.*;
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
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The weekly inbox, the push settings and the device registration over real HTTP: security filter chain, JWT
 * decoder, method security, bean validation, error mapping and JSON shapes. Without a database: the session
 * service, the repository and the transaction manager are stand-ins; PartnerJourneyTest covers the real ones.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class NotificationSettingsHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String WEEKLY = "/api/v1/notifications/weekly";
  static final String SETTINGS = "/api/v1/notifications/settings";
  static final String DEVICE = "/api/v1/devices/token";
  static final String LANGUAGE = "/api/v1/notifications/language";
  static final List<String> WITHOUT_INBOX = List.of("PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE");
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean NotificationRepository repository;
  @TestBean(name = "notificationTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final String valid = "{\"offers\":false,\"partners\":true,\"prizes\":true,\"store\":true,\"savings\":false,"
      + "\"orders\":true,\"support\":true,\"quietHours\":{\"enabled\":true,\"start\":\"23:00\",\"end\":\"07:30\"}}";

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/notification_settings_http", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-settings-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/notification_settings_http");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  @Test
  void everyReceiverSetsTheLanguageOfItsNotificationsAndNothingElseIsAccepted() throws Exception {
    for (String role : List.of("MEMBER", "FAMILY_MEMBER", "PARTNER", "ADMIN", "SUPER_ADMIN"))
      assertStatus(204, send("PUT", LANGUAGE, "{\"language\":\"ku\"}", token(role)));
    verify(repository, times(5)).saveLanguage(eq(actor), eq("ku"), any());
    for (String bad : List.of("{}", "{\"language\":null}", "{\"language\":\"fr\"}", "{\"language\":\"EN\"}"))
      assertStatus(400, send("PUT", LANGUAGE, bad, token("MEMBER")));
    for (String role : WITHOUT_INBOX)
      assertStatus(403, send("PUT", LANGUAGE, "{\"language\":\"en\"}", token(role)));
    assertStatus(401, send("PUT", LANGUAGE, "{\"language\":\"en\"}", null));
    verifyNoMoreInteractions(ignoreStubs(repository));
  }

  @BeforeEach
  void nothingUnread() {
    when(repository.unreadSummary(actor)).thenReturn(new Unread(0, 0, 0));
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

  @Test
  void everyRouteNeedsASession() throws Exception {
    assertStatus(401, send("GET", WEEKLY, null, null));
    assertStatus(401, send("GET", SETTINGS, null, null));
    assertStatus(401, send("PUT", SETTINGS, valid, null));
    assertStatus(401, send("PUT", DEVICE, "{\"token\":\"t\",\"platform\":\"ANDROID\"}", null));
    verifyNoInteractions(repository);
  }

  @Test
  void onlyInboxRolesReadAWeek() throws Exception {
    for (String role : WITHOUT_INBOX) assertError(403, "FORBIDDEN", send("GET", WEEKLY, null, token(role)));
    verifyNoInteractions(repository);
  }

  @Test
  void onlyMembersReadAndSaveSettings() throws Exception {
    var others = new ArrayList<>(WITHOUT_INBOX);
    others.addAll(List.of("PARTNER", "SUPER_ADMIN", "ADMIN"));
    for (String role : others) {
      String access = token(role);
      assertError(403, "FORBIDDEN", send("GET", SETTINGS, null, access));
      assertError(403, "FORBIDDEN", send("PUT", SETTINGS, valid, access));
    }
    verifyNoInteractions(repository);
  }

  @Test
  void anEmptyWeekHasItsBoundsAndExplicitNulls() throws Exception {
    for (String role : List.of("MEMBER", "PARTNER")) {
      var response = send("GET", WEEKLY, null, token(role));
      assertStatus(200, response);
      assertTrue(response.body().matches("\\{\"weekStart\":\"[0-9-]{10}T21:00:00Z\",\"weekEnd\":\"[0-9-]{10}T21:00:00Z\","
          + "\"items\":\\[],\"hasMore\":false,\"nextBeforeCreatedAt\":null,\"nextBeforeId\":null,"
          + "\"unread\":\\{\"total\":0,\"support\":0,\"store\":0,\"rewards\":0,\"jovx\":0}}"), response.body());
      verify(sessions).requireRole(eq(actor), any(), eq(role));
    }
    verify(repository, times(2)).week(eq(actor), any(), isNull(), eq(31));
  }

  @Test
  void itemsCarryTheirDestinationInTheWeekAndInTheOldInbox() throws Exception {
    var ticket = UUID.randomUUID();
    var reply = new Notification(UUID.randomUUID(), actor, "SUPPORT_REPLY", "title", "body",
        Map.of("ticketId", ticket.toString()), Instant.parse("2026-11-26T09:00:00.000001Z"), null);
    when(repository.week(eq(actor), any(), any(), anyInt())).thenReturn(List.of(reply, reply));
    when(repository.inbox(actor, 0, 30)).thenReturn(List.of(reply));
    String access = token("MEMBER");
    String item = "\"createdAt\":\"2026-11-26T09:00:00.000001Z\",\"read\":false,\"category\":\"SUPPORT\","
        + "\"actionType\":\"support\",\"actionValue\":\"" + ticket + "\",\"priority\":\"NORMAL\"}";

    var week = send("GET", WEEKLY + "?limit=1", null, access);
    var inbox = send("GET", "/api/v1/notifications", null, access);

    assertStatus(200, week);
    assertStatus(200, inbox);
    assertTrue(week.body().contains(item), week.body());
    assertTrue(week.body().contains("\"hasMore\":true,\"nextBeforeCreatedAt\":\"2026-11-26T09:00:00.000001Z\","
        + "\"nextBeforeId\":\"" + reply.id() + "\""), week.body());
    assertTrue(inbox.body().contains(item), inbox.body());
  }

  @Test
  void badWeeksAndCursorsAnswerTheUniformError() throws Exception {
    String access = token("MEMBER");
    for (String offset : List.of("-1", "5201"))
      assertError(400, "INVALID_WEEK", send("GET", WEEKLY + "?weekOffset=" + offset, null, access));
    assertError(400, "INVALID_REQUEST", send("GET", WEEKLY + "?weekOffset=abc", null, access));
    assertError(400, "INVALID_REQUEST", send("GET", WEEKLY + "?limit=abc", null, access));
    String id = UUID.randomUUID().toString();
    for (String query : List.of("beforeId=" + id, "beforeCreatedAt=2026-11-26T09:00:00Z", "beforeId=&beforeCreatedAt=",
        "beforeCreatedAt=2020-01-01T00:00:00Z&beforeId=" + id, "beforeCreatedAt=nope&beforeId=" + id,
        "beforeCreatedAt=2026-11-26T09:00:00Z&beforeId=nope"))
      assertError(400, "INVALID_CURSOR", send("GET", WEEKLY + "?" + query, null, access));
    verify(repository, never()).week(any(), any(), any(), anyInt());
    assertStatus(200, send("GET", WEEKLY + "?weekOffset=5200", null, access));
  }

  @Test
  void settingsAreReadWithDefaultsAndSavedWhole() throws Exception {
    String access = token("MEMBER");
    var defaults = send("GET", SETTINGS, null, access);
    assertStatus(200, defaults);
    assertEquals("{\"offers\":true,\"partners\":true,\"prizes\":true,\"store\":true,\"savings\":true,"
        + "\"orders\":true,\"support\":true,\"quietHours\":{\"enabled\":false,\"start\":\"22:00\","
        + "\"end\":\"08:00\"}}", defaults.body());

    var saved = send("PUT", SETTINGS, valid, access);
    assertStatus(200, saved);
    assertEquals(valid, saved.body());
    verify(repository).savePushSettings(eq(actor), any(), any());
  }

  @Test
  void invalidSettingsStoreNothing() throws Exception {
    String access = token("MEMBER");
    for (String invalid : List.of("{}", "{", valid.replace("\"offers\":false,", ""),
        valid.replace("\"support\":true", "\"support\":null"),
        valid.replace(",\"quietHours\":{\"enabled\":true,\"start\":\"23:00\",\"end\":\"07:30\"}", ""),
        valid.replace("\"enabled\":true,", ""), valid.replace("23:00", "24:00"), valid.replace("23:00", "7:00"),
        valid.replace("23:00", "23:60"), valid.replace("23:00", "23:00:00"),
        valid.replace("\"offers\":false", "\"offers\":false,\"membership\":false")))
      assertError(400, "INVALID_REQUEST", send("PUT", SETTINGS, invalid, access));
    for (String end : List.of("23:00", "15:01"))
      assertError(400, "INVALID_QUIET_HOURS", send("PUT", SETTINGS, valid.replace("07:30", end), access));
    verify(repository, never()).savePushSettings(any(), any(), any());
  }

  @Test
  void aDeviceRegistersWithOrWithoutItsVersionAndLocale() throws Exception {
    String access = token("MEMBER"), start = "{\"token\":\"device\",\"platform\":\"ANDROID\"";
    assertStatus(204, send("PUT", DEVICE, start + "}", access));
    assertStatus(204, send("PUT", DEVICE, start + ",\"appVersion\":null,\"locale\":null}", access));
    verify(repository, times(2)).saveToken(eq(actor), eq("device"), eq(Platform.ANDROID), isNull(), isNull(), any());
    String version = "v".repeat(64), locale = "l".repeat(32);
    assertStatus(204,
        send("PUT", DEVICE, start + ",\"appVersion\":\"" + version + "\",\"locale\":\"" + locale + "\"}", access));
    verify(repository).saveToken(eq(actor), eq("device"), eq(Platform.ANDROID), eq(version), eq(locale), any());
    for (String extra : List.of("\"appVersion\":\"" + version + "v\"", "\"locale\":\"" + locale + "l\"",
        "\"appVersion\":\"a\\u0000\"", "\"locale\":\"a\\nb\""))
      assertError(400, "INVALID_REQUEST", send("PUT", DEVICE, start + "," + extra + "}", access));
    verify(repository, times(3)).saveToken(any(), any(), any(), any(), any(), any());
  }
}
