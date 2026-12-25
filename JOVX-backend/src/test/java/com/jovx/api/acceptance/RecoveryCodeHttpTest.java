package com.jovx.api.acceptance;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.membership.dto.MembershipDtos.ClaimRequest;
import com.jovx.api.membership.dto.MembershipDtos.ClaimResult;
import com.jovx.api.membership.service.MemberSelfService;
import com.jovx.api.security.api.IssuedRecoveryCode;
import com.jovx.api.security.api.WeakPinException;
import com.jovx.api.security.internal.recovery.PinRecoveryService;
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
 * The recovery code routes over real HTTP: security filter chain, payload bound, JWT decoder, method
 * security, bean validation, error mapping and JSON shapes. Without a database: the services and the rate
 * limiter are stand-ins; PinRecoveryServiceTest and PartnerJourneyTest cover the rules.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class RecoveryCodeHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String RESET = "/api/v1/auth/pin-reset";
  static final String ROTATE = "/api/v1/member/recovery-code/rotation";
  static final String CLAIM = "/api/v1/member/claim";
  static final String RESET_BODY =
      "{\"username\":\"+12025550100\",\"recoveryCode\":\"RC-ABCD-EFGH-JKMN\",\"newPin\":\"" + OK_PIN_2 + "\"}";
  static final String PIN = "{\"currentPin\":\"" + OK_PIN + "\"}";
  static final String CLAIM_BODY = "{\"cardCode\":\"JVXC-1\",\"phone\":\"+12025550100\",\"pin\":\"" + OK_PIN + "\"}";
  static final IssuedRecoveryCode ISSUED = new IssuedRecoveryCode("RC-WXYZ-2345-6789");
  static final String ISSUED_JSON = "{\"recoveryCode\":\"RC-WXYZ-2345-6789\"}";
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean PinRecoveryService recovery;
  @MockitoBean MemberSelfService members;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/recovery_http_only", "unused", "unused");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/recovery_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
    r.add("jovx.security.client-ip-header", () -> "CF-Connecting-IP");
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

  static void assertIssued(HttpResponse<String> response) {
    assertEquals(200, response.statusCode(), response.body());
    assertEquals(ISSUED_JSON, response.body());
    assertEquals("no-store", response.headers().firstValue("Cache-Control").orElse(""));
  }

  @Test
  void thePinResetIsPublicRateLimitedAndAnswersTheNextCode() throws Exception {
    when(recovery.reset("+12025550100", "RC-ABCD-EFGH-JKMN", OK_PIN_2, "127.0.0.1")).thenReturn(ISSUED);
    assertIssued(send("POST", RESET, RESET_BODY, null));
    verify(limiter).consume(eq("recovery"), anyString());
    verifyNoMoreInteractions(limiter);
  }

  /** The limiter and the recovery ceiling both count the client the proxy names, not the proxy. */
  @Test
  void bothLimitsCountTheAddressTheProxyReports() throws Exception {
    when(recovery.reset(any(), any(), any(), eq("203.0.113.7"))).thenReturn(ISSUED);
    var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + RESET))
        .header("Content-Type", "application/json").header("CF-Connecting-IP", "203.0.113.7")
        .header("X-Forwarded-For", "198.51.100.1").POST(HttpRequest.BodyPublishers.ofString(RESET_BODY)).build();
    assertIssued(client.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8)));
    verify(limiter).consume("recovery", "203.0.113.7");
  }

  @Test
  void onlyThatExactPostIsPublic() throws Exception {
    for (var response : List.of(send("GET", RESET, null, null), send("PUT", RESET, RESET_BODY, null),
        send("POST", RESET + "/other", RESET_BODY, null), send("POST", RESET + "/", RESET_BODY, null),
        send("POST", "/api/v1/auth/other", RESET_BODY, null), send("POST", ROTATE, PIN, null)))
      assertEquals(401, response.statusCode(), response.uri().toString());
    verifyNoInteractions(recovery);
  }

  @Test
  void aRefusedResetIsTheOneUniformError() throws Exception {
    when(recovery.reset(any(), any(), any(), any())).thenThrow(new AuthFailure(400, "INVALID_RECOVERY"));
    assertError(400, "INVALID_RECOVERY", send("POST", RESET, RESET_BODY, null));
  }

  @Test
  void aBusyResetAsksToRetry() throws Exception {
    when(recovery.reset(any(), any(), any(), any())).thenThrow(new AuthFailure(503, "RECOVERY_BUSY", 2));
    var busy = send("POST", RESET, RESET_BODY, null);
    assertError(503, "RECOVERY_BUSY", busy);
    assertEquals("2", busy.headers().firstValue("Retry-After").orElse(""));
  }

  @Test
  void aMalformedResetIsRefusedBeforeAnyCheck() throws Exception {
    for (String invalid : List.of("{}", "not json",
        RESET_BODY.replace(OK_PIN_2, "12345"), RESET_BODY.replace(OK_PIN_2, "abcdef"),
        RESET_BODY.replace("+12025550100", " "), RESET_BODY.replace("+12025550100", "1".repeat(65)),
        RESET_BODY.replace("RC-ABCD-EFGH-JKMN", ""), RESET_BODY.replace("RC-ABCD-EFGH-JKMN", "A".repeat(65)),
        RESET_BODY.replace("}", ",\"extra\":1}"))) {
      var response = send("POST", RESET, invalid, null);
      assertError(400, "INVALID_REQUEST", response);
    }
    verifyNoInteractions(recovery);
  }

  @Test
  void theBodyIsBoundedAndTheLimiterAnswersBeforeTheService() throws Exception {
    assertError(413, "REQUEST_TOO_LARGE", send("POST", RESET, RESET_BODY + " ".repeat(4096), null));
    doThrow(new AuthFailure(429, "RATE_LIMITED", 600)).when(limiter).consume(eq("recovery"), anyString());
    var limited = send("POST", RESET, RESET_BODY, null);
    assertError(429, "RATE_LIMITED", limited);
    assertEquals("600", limited.headers().firstValue("Retry-After").orElse(""));
    doThrow(new DataAccessResourceFailureException("down")).when(limiter).consume(eq("recovery"), anyString());
    assertError(503, "AUTH_UNAVAILABLE", send("POST", RESET, RESET_BODY, null));
    verifyNoInteractions(recovery);
  }

  @Test
  void onlyAMemberRotates() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE"))
      assertError(403, "FORBIDDEN", send("POST", ROTATE, PIN, token(role)));
    verifyNoInteractions(recovery);
  }

  @Test
  void aMemberRotatesWithTheCurrentPin() throws Exception {
    String access = token("MEMBER");
    when(recovery.rotate(eq(actor), any(), eq(OK_PIN))).thenReturn(ISSUED);
    assertIssued(send("POST", ROTATE, PIN, access));
    for (String invalid : List.of("{}", "{\"currentPin\":null}", "{\"currentPin\":\"12345\"}", "not json"))
      assertError(400, "INVALID_REQUEST", send("POST", ROTATE, invalid, access));
    verify(recovery).rotate(any(), any(), any());

    doThrow(new AuthFailure(400, "CURRENT_PIN_INCORRECT")).when(recovery).rotate(any(), any(), any());
    assertError(400, "CURRENT_PIN_INCORRECT", send("POST", ROTATE, PIN, access));
    doThrow(new AuthFailure(423, "ACCOUNT_LOCKED", 900)).when(recovery).rotate(any(), any(), any());
    var locked = send("POST", ROTATE, PIN, access);
    assertError(423, "ACCOUNT_LOCKED", locked);
    assertEquals("900", locked.headers().firstValue("Retry-After").orElse(""));
    doThrow(new AuthFailure(429, "RATE_LIMITED", 3600)).when(recovery).rotate(any(), any(), any());
    var limited = send("POST", ROTATE, PIN, access);
    assertError(429, "RATE_LIMITED", limited);
    assertEquals("3600", limited.headers().firstValue("Retry-After").orElse(""));
  }

  @Test
  void theClaimAnswersNoCodeWhenTheCardCameWithOne() throws Exception {
    when(members.claim(any(ClaimRequest.class))).thenReturn(new ClaimResult(null));
    var kept = send("POST", CLAIM, CLAIM_BODY, null);
    assertEquals(200, kept.statusCode(), kept.body());
    assertEquals("{\"recoveryCode\":null}", kept.body());
    assertEquals("no-store", kept.headers().firstValue("Cache-Control").orElse(""));
    verify(limiter).consume(eq("claim"), anyString());
    // A membership sold before cards carried a code.
    when(members.claim(any(ClaimRequest.class))).thenReturn(new ClaimResult(ISSUED.recoveryCode()));
    assertIssued(send("POST", CLAIM, CLAIM_BODY, null));
    when(members.claim(any(ClaimRequest.class)))
        .thenThrow(new DomainException(DomainException.Kind.CONFLICT, "ACCOUNT_ALREADY_CLAIMED"));
    assertError(409, "ACCOUNT_ALREADY_CLAIMED", send("POST", CLAIM, CLAIM_BODY, null));
  }

  /** A weak PIN is its own error, 400 PIN_TOO_WEAK, never the INVALID_REQUEST of a malformed one. */
  @Test
  void aWeakPinIsItsOwnErrorOnTheClaimTheResetAndTheOwnPinChange() throws Exception {
    when(members.claim(any(ClaimRequest.class))).thenThrow(new WeakPinException());
    var claim = send("POST", CLAIM, CLAIM_BODY.replace(OK_PIN, weakPin()), null);
    assertError(400, "PIN_TOO_WEAK", claim);
    assertEquals("no-store", claim.headers().firstValue("Cache-Control").orElse(""));
    verify(members).claim(argThat(r -> weakPin().equals(r.pin())));

    when(recovery.reset(any(), any(), eq(weakPin()), any())).thenThrow(new WeakPinException());
    assertError(400, "PIN_TOO_WEAK", send("POST", RESET, RESET_BODY.replace(OK_PIN_2, weakPin()), null));

    doThrow(new WeakPinException()).when(sessions).changeOwnPin(any(), any(), any(), eq(weakPin()));
    assertError(400, "PIN_TOO_WEAK", send("PUT", "/api/v1/account/pin",
        "{\"currentPin\":\"" + OK_PIN + "\",\"newPin\":\"" + weakPin() + "\"}", token("MEMBER")));

    // A malformed PIN never reaches the policy and keeps its own answer.
    assertError(400, "INVALID_REQUEST", send("POST", CLAIM, CLAIM_BODY.replace(OK_PIN, "12345"), null));
    assertError(400, "INVALID_REQUEST", send("POST", RESET, RESET_BODY.replace(OK_PIN_2, "12345"), null));
    assertError(400, "INVALID_REQUEST", send("PUT", "/api/v1/account/pin",
        "{\"currentPin\":\"" + OK_PIN + "\",\"newPin\":\"12345\"}", token("MEMBER")));
  }

  @Test
  void requestsAndAnswersNeverPrintTheirSecrets() {
    String printed = new com.jovx.api.security.internal.web.RecoveryCodeController.RecoverPinRequest(
            "+12025550100", "RC-ABCD-EFGH-JKMN", OK_PIN_2).toString()
        + new com.jovx.api.security.internal.web.RecoveryCodeController.RotateRecoveryCodeRequest(OK_PIN) + ISSUED
        + new ClaimResult("RC-ABCD-EFGH-JKMN") + new com.jovx.api.security.api.PrintedRecoveryCode("{bcrypt}WXYZ")
        + new com.jovx.api.membership.dto.MembershipDtos.SellMembershipRequest(UUID.randomUUID(), "Member",
            "+12025550100", "JVXC-1", "RC-ABCD-EFGH-JKMN", UUID.randomUUID(), null);
    for (String secret : List.of("12025550100", "ABCD", OK_PIN_2, OK_PIN, "WXYZ"))
      assertFalse(printed.contains(secret), printed);
  }
}
