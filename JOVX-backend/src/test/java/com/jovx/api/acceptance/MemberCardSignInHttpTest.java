package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.dto.MembershipDtos.*;
import com.jovx.api.membership.model.MembershipModels.CardSignInState;
import com.jovx.api.membership.service.MemberCardSignInService;
import com.jovx.api.security.api.LoginResult;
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
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.dao.DataAccessResourceFailureException;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

/**
 * The two routes of the sign-in by the scanned card over real HTTP: security filter chain, payload bound,
 * rate limiter buckets, bean validation, error mapping and JSON shapes. Without a database: the services and
 * the rate limiter are stand-ins; MemberCardSignInServiceTest, CardSignInTest and PartnerJourneyTest cover the
 * rules, the lockout and the real session.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class MemberCardSignInHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String STATE = "/api/v1/member/card-state";
  static final String LOGIN = "/api/v1/member/card-login";
  static final String STATE_BODY = "{\"cardCode\":\"JVXC-1\"}";
  static final String LOGIN_BODY = "{\"cardCode\":\"JVXC-1\",\"pin\":\"048291\"}";
  static final String PHONE_BODY = "{\"username\":\"+12025550100\",\"password\":\"048291\"}";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean MemberCardSignInService cards;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/card_signin_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-recovery-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/card_signin_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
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

  static final LoginResult SESSION = new LoginResult(true,
      new LoginResult.AccountView(UUID.fromString("11111111-2222-3333-4444-555555555555"), "MEMBER"),
      new LoginResult.TokenPair("access", "refresh", 86400, 1797240000L, "bearer", Instant.parse("2026-12-21T00:00:00Z")));

  @Test
  void bothRoutesArePublicRateLimitedInTheirOwnBucketAndCacheNothing() throws Exception {
    when(cards.state(any(CardStateRequest.class))).thenReturn(new CardStateView(CardSignInState.ACTIVATED));
    when(cards.login(any(CardLoginRequest.class))).thenReturn(SESSION);
    var state = send("POST", STATE, STATE_BODY, null);
    assertEquals(200, state.statusCode(), state.body());
    assertEquals("{\"state\":\"ACTIVATED\"}", state.body());
    assertEquals("no-store", state.headers().firstValue("Cache-Control").orElse(""));
    var login = send("POST", LOGIN, LOGIN_BODY, null);
    assertEquals(200, login.statusCode(), login.body());
    assertEquals("no-store", login.headers().firstValue("Cache-Control").orElse(""));
    // "card-login" also ends with "login": it must not spend the phone sign-in bucket.
    verify(limiter).consume(eq("card-state"), eq("127.0.0.1"));
    verify(limiter).consume(eq("card-login"), eq("127.0.0.1"));
    verifyNoMoreInteractions(limiter);
    verify(cards).state(new CardStateRequest("JVXC-1"));
    verify(cards).login(new CardLoginRequest("JVXC-1", "048291"));
  }

  @Test
  void everyStateIsAnswered() throws Exception {
    for (var state : CardSignInState.values()) {
      when(cards.state(any(CardStateRequest.class))).thenReturn(new CardStateView(state));
      var response = send("POST", STATE, STATE_BODY, null);
      assertEquals(200, response.statusCode(), response.body());
      assertEquals("{\"state\":\"" + state + "\"}", response.body());
    }
  }

  @Test
  void theCardSessionIsByteForByteThePhoneSession() throws Exception {
    when(cards.login(any(CardLoginRequest.class))).thenReturn(SESSION);
    when(sessions.login("+12025550100", "048291")).thenReturn(SESSION);
    var byCard = send("POST", LOGIN, LOGIN_BODY, null);
    var byPhone = send("POST", "/api/v1/auth/login", PHONE_BODY, null);
    assertEquals(200, byPhone.statusCode(), byPhone.body());
    assertEquals(byPhone.body(), byCard.body());
    assertTrue(byCard.body().contains("\"access_token\":\"access\""), byCard.body());
    assertTrue(byCard.body().contains("\"refresh_expires_at\""), byCard.body());
  }

  /** The apps parse this exact shape; it was this string before the sign-in by card existed. */
  static final String SESSION_JSON = "{\"ok\":true,\"account\":{\"id\":\"11111111-2222-3333-4444-555555555555\",\"role\":\"MEMBER\"},"
      + "\"session\":{\"access_token\":\"access\",\"refresh_token\":\"refresh\",\"expires_in\":86400,\"expires_at\":1797240000,"
      + "\"token_type\":\"bearer\",\"refresh_expires_at\":\"2026-12-21T00:00:00Z\"}}";

  @Test
  void theSessionJsonIsPinnedByteForByte() throws Exception {
    when(cards.login(any(CardLoginRequest.class))).thenReturn(SESSION);
    when(sessions.login("+12025550100", "048291")).thenReturn(SESSION);
    assertEquals(SESSION_JSON, send("POST", "/api/v1/auth/login", PHONE_BODY, null).body());
    assertEquals(SESSION_JSON, send("POST", LOGIN, LOGIN_BODY, null).body());
  }

  @Test
  void theLoginBucketsAreUnchanged() throws Exception {
    when(sessions.login(any(), any())).thenReturn(SESSION);
    send("POST", "/api/v1/auth/login", PHONE_BODY, null);
    send("POST", "/api/v1/auth/refresh", "{\"refresh_token\":\"" + "a".repeat(43) + "\"}", null);
    verify(limiter).consume(eq("login"), anyString());
    verify(limiter).consume(eq("token"), anyString());
    verifyNoMoreInteractions(limiter);
  }

  @Test
  void onlyThoseExactPostsArePublic() throws Exception {
    for (String path : List.of(STATE, LOGIN))
      for (var response : List.of(send("GET", path, null, null), send("PUT", path, STATE_BODY, null),
          send("POST", path + "/other", STATE_BODY, null), send("POST", path + "/", STATE_BODY, null)))
        assertEquals(401, response.statusCode(), response.uri().toString());
    verifyNoInteractions(cards);
  }

  @Test
  void theCardCodeIsNeverInAUrl() throws Exception {
    assertEquals(401, send("GET", STATE + "?cardCode=JVXC-1", null, null).statusCode());
    assertEquals(401, send("GET", LOGIN + "/JVXC-1", null, null).statusCode());
    verifyNoInteractions(cards);
  }

  @Test
  void everyRefusalOfTheLoginIsTheSharedErrorShape() throws Exception {
    when(cards.login(any(CardLoginRequest.class))).thenThrow(new AuthFailure(401, "INVALID_CREDENTIALS"));
    assertError(401, "INVALID_CREDENTIALS", send("POST", LOGIN, LOGIN_BODY, null));
    when(cards.login(any(CardLoginRequest.class)))
        .thenThrow(new DomainException(DomainException.Kind.CONFLICT, "CARD_SUSPENDED"));
    assertError(409, "CARD_SUSPENDED", send("POST", LOGIN, LOGIN_BODY, null));
    when(cards.login(any(CardLoginRequest.class))).thenThrow(new AuthFailure(423, "ACCOUNT_LOCKED", 900));
    var locked = send("POST", LOGIN, LOGIN_BODY, null);
    assertError(423, "ACCOUNT_LOCKED", locked);
    assertEquals("900", locked.headers().firstValue("Retry-After").orElse(""));
  }

  @Test
  void aMalformedRequestIsRefusedBeforeTheService() throws Exception {
    for (String invalid : List.of("{}", "not json", "", "{\"cardCode\":null,\"pin\":\"048291\"}",
        LOGIN_BODY.replace("JVXC-1", " "), LOGIN_BODY.replace("JVXC-1", "J".repeat(201)),
        LOGIN_BODY.replace("048291", "12345"), LOGIN_BODY.replace("048291", "abcdef"),
        LOGIN_BODY.replace("048291", "0482911"), "{\"cardCode\":\"JVXC-1\"}",
        LOGIN_BODY.replace("}", ",\"extra\":1}")))
      assertError(400, "INVALID_REQUEST", send("POST", LOGIN, invalid, null));
    for (String invalid : List.of("{}", "not json", "{\"cardCode\":\"\"}", "{\"cardCode\":\"" + "J".repeat(201) + "\"}",
        STATE_BODY.replace("}", ",\"extra\":1}")))
      assertError(400, "INVALID_REQUEST", send("POST", STATE, invalid, null));
    verifyNoInteractions(cards);
  }

  @Test
  void theBodiesAreBoundedAndTheLimiterAnswersBeforeTheService() throws Exception {
    for (String path : List.of(STATE, LOGIN)) {
      assertError(413, "REQUEST_TOO_LARGE", send("POST", path, STATE_BODY + " ".repeat(4096), null));
      String bucket = path.equals(STATE) ? "card-state" : "card-login";
      doThrow(new AuthFailure(429, "RATE_LIMITED", 600)).when(limiter).consume(eq(bucket), anyString());
      var limited = send("POST", path, LOGIN_BODY, null);
      assertError(429, "RATE_LIMITED", limited);
      assertEquals("600", limited.headers().firstValue("Retry-After").orElse(""));
      doThrow(new DataAccessResourceFailureException("down")).when(limiter).consume(eq(bucket), anyString());
      assertError(503, "AUTH_UNAVAILABLE", send("POST", path, LOGIN_BODY, null));
    }
    verifyNoInteractions(cards);
  }

  @Test
  void aRefusedSignInIsNotCachedAndNothingSecretIsPrinted() {
    String printed = new CardLoginRequest("JVXC-SECRET-1", "048291").toString() + new CardStateRequest("JVXC-SECRET-1")
        + SESSION + SESSION.session();
    for (String secret : List.of("JVXC-SECRET-1", "048291", "access", "refresh"))
      assertFalse(printed.contains(secret), printed);
  }
}
