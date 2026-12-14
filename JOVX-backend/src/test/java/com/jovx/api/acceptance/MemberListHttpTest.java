package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.notifications.service.NotificationService;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.security.api.MemberAccountErasure;
import com.jovx.api.security.api.FamilyAccounts;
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
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Administration's family account routes over real HTTP: security filter chain, JWT decoder, method security,
 * bean validation, error mapping and JSON shapes. Without a database: the session service, the repositories,
 * the account commands and the transaction manager are stand-ins.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class MemberListHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final Instant NOW = Instant.now();
  @LocalServerPort int port;
  /** Its own module and table; the removal only has to call it. */
  @MockitoBean com.jovx.api.ratings.api.RatingErasure ratings;
  @MockitoBean com.jovx.api.catalog.api.ProductFavouriteErasure favourites;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean MembershipRepository memberships;
  @MockitoBean FamilyAccountRepository families;
  @MockitoBean FamilyAccounts accounts;
  @MockitoBean AccountDirectory directory;
  @MockitoBean NotificationService notifications;
  @MockitoBean(extraInterfaces = MemberAccountErasure.class) ErasedAccounts erased;
  @TestBean(name = "membershipTransactions", methodName = "noDatabaseTransactions") TransactionTemplate membershipTx;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID staff = UUID.randomUUID();
  final UUID holder = UUID.randomUUID();
  final UUID planId = UUID.randomUUID();
  final UUID sara = UUID.randomUUID();
  static final String LIST = "/api/v1/admin/members";

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/member_list_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-member-list-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/member_list_http_only");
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
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(staff.toString())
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


  @Test
  void probe() throws Exception {
    String access = token("SUPER_ADMIN");
    for (String path : List.of("/api/v1/admin/partners?status=BOGUS", "/api/v1/admin/partners?limit=101",
        "/api/v1/admin/partners?limit=abc", "/api/v1/admin/partners?q=" + "a".repeat(101),
        LIST + "?state=BOGUS", LIST + "?limit=101", LIST + "?limit=abc", LIST + "?activated=maybe",
        LIST + "?planId=x", LIST + "?cardStatus=IN_STOCK", LIST + "?offset=-1", LIST + "?q=" + "a".repeat(101))) {
      var r = send("GET", path, null, access);
      System.out.println("PROBE " + path.substring(0, Math.min(60, path.length())) + " -> " + r.statusCode() + " " + r.body());
    }
  }
}
