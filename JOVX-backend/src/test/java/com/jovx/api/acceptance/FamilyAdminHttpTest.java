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
class FamilyAdminHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final Instant NOW = Instant.now();
  @LocalServerPort int port;
  /** Its own module and table; the removal only has to call it. */
  @MockitoBean com.jovx.api.ratings.api.RatingErasure ratings;
  @MockitoBean com.jovx.api.catalog.api.ProductFavouriteErasure favourites;
  @MockitoBean com.jovx.api.partners.api.PartnerFavouriteErasure partnerFavourites;
  /** Sales' answer; its table is not under test here. */
  @MockitoBean com.jovx.api.membership.api.FamilyPoints familyPoints;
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
  final String list = "/api/v1/admin/members/" + holder + "/family-accounts";
  final String removal = list + "/" + sara + "/removal";

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/family_admin_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-family-admin-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/family_admin_http_only");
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

  List<HttpResponse<String>> calls(String token) throws Exception {
    return List.of(send("GET", list, null, token), send("POST", removal, null, token),
        send("POST", removal, "{\"reason\":\"not the family's phone\"}", token));
  }

  /** Ahmad holds a card on a two-slot plan and Sara is his one family account. */
  void aHolderWithOneFamilyAccount() {
    var row = new Member(holder, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(30)));
    when(memberships.member(holder)).thenReturn(Optional.of(row));
    when(memberships.memberForUpdate(holder)).thenReturn(Optional.of(row));
    when(memberships.plan(planId)).thenReturn(Optional.of(new Plan(planId, "Family", 1900, "SYP", 12, 2, true)));
    var family = new FamilyAccount(sara, holder, UUID.randomUUID(), NOW, null);
    when(families.current(holder)).thenReturn(List.of(family));
    when(families.find(sara)).thenReturn(Optional.of(family));
    when(directory.summaries(any())).thenAnswer(i -> {
      var result = new HashMap<UUID, AccountDirectory.AccountSummary>();
      for (UUID id : i.<Collection<UUID>>getArgument(0))
        result.put(id, new AccountDirectory.AccountSummary(id, "Sara", "+12025550101", "ACTIVE", NOW));
      return result;
    });
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    for (var response : calls(null)) assertEquals(401, response.statusCode(), response.uri().toString());
    verifyNoInteractions(memberships, families, accounts, notifications);
  }

  @Test
  void onlySuperAdminOrMemberManageReachesTheRoutes() throws Exception {
    for (String role : List.of("MEMBER", "FAMILY_MEMBER", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN", "ADMIN_EMPLOYEE")) {
      for (var response : calls(token(role))) assertError(403, "FORBIDDEN", response);
    }
    // Another administration permission is not this one.
    for (String role : List.of("ADMIN", "ADMIN_EMPLOYEE")) {
      for (var response : calls(token(role, "support.manage", "account.deletion.manage")))
        assertError(403, "FORBIDDEN", response);
    }
    verify(sessions, never()).require(any(), any(), any());
    verifyNoInteractions(memberships, families, accounts, notifications);
  }

  @Test
  void thePermissionIsCheckedAgainInsideTheService() throws Exception {
    aHolderWithOneFamilyAccount();
    // The token still carries the permission; the stored account has lost it since.
    doThrow(new AuthFailure(403, "FORBIDDEN")).when(sessions).require(any(), any(), any());
    for (var response : calls(token("ADMIN", "member.manage"))) assertError(403, "FORBIDDEN", response);
    verify(sessions, times(3)).require(eq(staff), any(), eq("member.manage"));
    verifyNoInteractions(memberships, families, accounts, notifications);
  }

  @Test
  void staffListAMembersFamilyAccounts() throws Exception {
    aHolderWithOneFamilyAccount();
    for (String access : List.of(token("SUPER_ADMIN"), token("ADMIN", "member.manage"))) {
      var response = send("GET", list, null, access);
      assertEquals(200, response.statusCode(), response.body());
      assertTrue(response.body().startsWith("{\"slots\":2,\"used\":1,\"accounts\":[{\"id\":\"" + sara
          + "\",\"name\":\"Sara\",\"phone\":\"+12025550101\",\"createdAt\":\""), response.body());
    }
    verify(sessions, times(2)).require(eq(staff), any(), eq("member.manage"));
    verify(families, never()).markRemoved(any(), any());
  }

  @Test
  void staffRemoveAFamilyAccountWithOrWithoutAReason() throws Exception {
    aHolderWithOneFamilyAccount();
    String access = token("ADMIN", "member.manage");

    var removed = send("POST", removal, "{\"reason\":\" not the family's phone \"}", access);
    assertEquals(204, removed.statusCode(), removed.body());
    assertEquals("", removed.body());
    verify(families).markRemoved(eq(sara), any());
    verify(accounts).close(eq(sara), any());
    verify(notifications).eraseAccount(sara);
    verify(ratings).eraseAccount(sara);
    verify(favourites).eraseAccount(sara);
    verify(partnerFavourites).eraseAccount(sara);
    verify(memberships).event(eq(holder), eq(staff), eq("FAMILY_ACCOUNT_REMOVED"), eq("not the family's phone"), any());
    verify(notifications).notify(eq(holder), eq("FAMILY_ACCOUNT_REMOVED"), anyString(), anyString(), eq(Map.of()), any());

    // "" is an empty body sent as application/json, which is what an HTTP client without a reason does.
    for (String body : Arrays.asList(null, "", "{}", "{\"reason\":null}", "{\"reason\":\"  \"}")) {
      var again = send("POST", removal, body, token("SUPER_ADMIN"));
      assertEquals(204, again.statusCode(), body + " " + again.body());
    }
    verify(memberships, times(5)).event(eq(holder), eq(staff), eq("FAMILY_ACCOUNT_REMOVED"), isNull(), any());
  }

  @Test
  void removingARemovedAccountSucceedsAndRecordsNothing() throws Exception {
    aHolderWithOneFamilyAccount();
    when(families.find(sara)).thenReturn(Optional.of(new FamilyAccount(sara, holder, UUID.randomUUID(), NOW, NOW)));

    var again = send("POST", removal, null, token("SUPER_ADMIN"));

    assertEquals(204, again.statusCode(), again.body());
    verify(families, never()).markRemoved(any(), any());
    verify(memberships, never()).event(any(), any(), any(), any(), any());
    verifyNoInteractions(accounts, notifications);
  }

  @Test
  void unknownMembersAndAccountsAreNotFound() throws Exception {
    String access = token("SUPER_ADMIN");
    assertError(404, "MEMBER_NOT_FOUND", send("GET", list, null, access));
    assertError(404, "MEMBER_NOT_FOUND", send("POST", removal, null, access));

    aHolderWithOneFamilyAccount();
    String unknown = list + "/" + UUID.randomUUID() + "/removal";
    assertError(404, "FAMILY_ACCOUNT_NOT_FOUND", send("POST", unknown, null, access));
    // Sara is a family account, but of another member.
    when(families.find(sara)).thenReturn(Optional.of(new FamilyAccount(sara, UUID.randomUUID(), UUID.randomUUID(), NOW, null)));
    assertError(404, "FAMILY_ACCOUNT_NOT_FOUND", send("POST", removal, null, access));
    verifyNoInteractions(accounts, notifications);
  }

  @Test
  void malformedInputIsRefusedBeforeAnythingIsRemoved() throws Exception {
    aHolderWithOneFamilyAccount();
    String access = token("SUPER_ADMIN");
    for (String invalid : List.of("not json", "{\"reason\":\"" + "a".repeat(301) + "\"}", "{\"reason\":{}}"))
      assertError(400, "INVALID_REQUEST", send("POST", removal, invalid, access));
    assertError(400, "INVALID_REQUEST", send("GET", "/api/v1/admin/members/not-a-uuid/family-accounts", null, access));
    assertError(400, "INVALID_REQUEST", send("POST", list + "/not-a-uuid/removal", null, access));
    verify(families, never()).markRemoved(any(), any());
    verifyNoInteractions(accounts, notifications);
  }
}
