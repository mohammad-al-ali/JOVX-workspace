package com.jovx.api.acceptance;

import static com.jovx.api.security.TestPins.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.model.MembershipModels.*;
import com.jovx.api.membership.repository.FamilyAccountRepository;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.notifications.service.NotificationService;
import com.jovx.api.points.repository.PointsRepository;
import com.jovx.api.sales.repository.SalesRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.FamilyAccounts;
import com.jovx.api.security.api.WeakPinException;
import com.jovx.api.security.internal.sessions.AttemptLimiter;
import com.jovx.api.security.internal.sessions.AuthFailure;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import com.jovx.api.sales.model.SalesModels.PurchaseFilter;
import com.jovx.api.sales.model.SalesModels.PurchaseSort;
import java.net.URI;
import java.net.URLEncoder;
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
 * The family account, savings and points routes over real HTTP: security filter chain, JWT decoder, method
 * security, bean validation, error mapping and JSON shapes. Without a database: the session service, the
 * repositories, the account commands and the transaction managers are stand-ins.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class FamilySavingsHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String ACCOUNTS = "/api/v1/member/family-accounts";
  static final String SAVINGS = "/api/v1/member/savings";
  static final String POINTS = "/api/v1/member/points";
  static final Instant NOW = Instant.now();
  @LocalServerPort int port;
  /** Its own module and table; the removal only has to call it. */
  @MockitoBean com.jovx.api.ratings.api.RatingErasure ratings;
  @MockitoBean com.jovx.api.catalog.api.ProductFavouriteErasure favourites;
  @MockitoBean com.jovx.api.partners.api.PartnerFavouriteErasure partnerFavourites;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean AttemptLimiter limiter;
  @MockitoBean MembershipRepository memberships;
  @MockitoBean FamilyAccountRepository families;
  @MockitoBean FamilyAccounts accounts;
  @MockitoBean AccountDirectory directory;
  @MockitoBean NotificationService notifications;
  @MockitoBean SalesRepository sales;
  @MockitoBean PointsRepository points;
  @MockitoBean com.jovx.api.partners.repository.PartnerLookupRepository partnerLookup;
  @TestBean(name = "membershipTransactions", methodName = "noDatabaseTransactions") TransactionTemplate membershipTx;
  @TestBean(name = "salesTransactions", methodName = "noDatabaseTransactions") TransactionTemplate salesTx;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final UUID holder = UUID.randomUUID();
  final UUID planId = UUID.randomUUID();
  final UUID created = UUID.randomUUID();
  final String requestId = UUID.randomUUID().toString();

  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(mock(PlatformTransactionManager.class));
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/family_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-family-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/family_http_only");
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

  String body(String name, String phone, String pin) {
    return "{\"requestId\":\"" + requestId + "\",\"name\":" + name + ",\"phone\":" + phone + ",\"pin\":" + pin + "}";
  }

  String sara() {
    return body("\"Sara\"", "\"+12025550101\"", "\"" + OK_PIN + "\"");
  }

  List<HttpResponse<String>> holderCalls(String token) throws Exception {
    return List.of(send("GET", ACCOUNTS, null, token), send("POST", ACCOUNTS, sara(), token),
        send("DELETE", ACCOUNTS + "/" + created, null, token));
  }

  /** The signed-in account is a card holder with a two-slot plan and a running term. */
  void aHolder() {
    var row = new Member(actor, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(30)));
    when(memberships.member(actor)).thenReturn(Optional.of(row));
    when(memberships.memberForUpdate(actor)).thenReturn(Optional.of(row));
    when(memberships.isMember(actor)).thenReturn(true);
    when(memberships.plan(planId)).thenReturn(Optional.of(new Plan(planId, "Family", 1900, "SYP", 12, 2, true)));
    when(directory.summaries(any())).thenAnswer(i -> {
      var result = new HashMap<UUID, AccountDirectory.AccountSummary>();
      for (UUID id : i.<Collection<UUID>>getArgument(0))
        result.put(id, new AccountDirectory.AccountSummary(id, "Sara", "+12025550101", "ACTIVE", NOW));
      return result;
    });
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    for (var response : holderCalls(null)) assertEquals(401, response.statusCode(), response.uri().toString());
    assertEquals(401, send("GET", SAVINGS, null, null).statusCode());
    assertEquals(401, send("GET", POINTS, null, null).statusCode());
    verifyNoInteractions(memberships, families, accounts, sales, points);
  }

  @Test
  void onlyTheCardHolderManagesFamilyAccounts() throws Exception {
    for (String role : List.of("FAMILY_MEMBER", "SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE")) {
      for (var response : holderCalls(token(role)))
        assertError(403, "FORBIDDEN", response);
    }
    verifyNoInteractions(memberships, families, accounts);
  }

  @Test
  void onlyTheHouseholdReadsSavingsAndTheHoldersPoints() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE")) {
      String access = token(role);
      assertError(403, "FORBIDDEN", send("GET", SAVINGS, null, access));
      assertError(403, "FORBIDDEN", send("GET", POINTS, null, access));
    }
    String family = token("FAMILY_MEMBER");
    assertError(403, "FORBIDDEN", send("GET", POINTS + "/history", null, family));
    assertError(403, "FORBIDDEN", send("GET", "/api/v1/member/me", null, family));
    assertError(403, "FORBIDDEN", send("GET", "/api/v1/notifications/settings", null, family));
    verifyNoInteractions(sales, points, families);
  }

  @Test
  void theHoldersListCarriesThePointsEachMemberEarnedForTheHolder() throws Exception {
    aHolder();
    var row = new FamilyAccount(created, actor, UUID.fromString(requestId), NOW, null);
    when(families.current(actor)).thenReturn(List.of(row));
    when(sales.pointsByBuyer(actor, List.of(created))).thenReturn(Map.of(created, 65L));

    var list = send("GET", ACCOUNTS, null, token("MEMBER"));

    assertEquals(200, list.statusCode(), list.body());
    assertTrue(list.body().contains("\"pointsEarned\":65"), list.body());
    // Only the holder: staff and partners are refused before anything is read, a family account has no list.
    for (String role : List.of("PARTNER", "ADMIN", "FAMILY_MEMBER"))
      assertError(403, "FORBIDDEN", send("GET", ACCOUNTS, null, token(role)));
    assertEquals(401, send("GET", ACCOUNTS, null, null).statusCode());
  }

  @Test
  void theHolderCreatesListsAndRemovesAFamilyAccount() throws Exception {
    aHolder();
    String access = token("MEMBER");
    when(accounts.create("Sara", "+12025550101", OK_PIN)).thenReturn(created);

    var made = send("POST", ACCOUNTS, sara(), access);
    assertEquals(201, made.statusCode(), made.body());
    for (String field : List.of("\"id\":\"" + created + "\"", "\"name\":\"Sara\"", "\"phone\":\"+12025550101\"",
        "\"createdAt\":\""))
      assertTrue(made.body().contains(field), field + " in " + made.body());
    assertFalse(made.body().contains(OK_PIN), "the PIN is never returned");
    verify(families).insert(argThat(f -> f.accountId().equals(created) && f.holder().equals(actor)
        && f.requestId().toString().equals(requestId) && f.removedAt() == null));
    // The service re-checks the stored account and session inside its transaction.
    verify(sessions).requireRole(eq(actor), any(), eq("MEMBER"));

    var row = new FamilyAccount(created, actor, UUID.fromString(requestId), NOW, null);
    when(families.current(actor)).thenReturn(List.of(row));
    var list = send("GET", ACCOUNTS, null, access);
    assertEquals(200, list.statusCode(), list.body());
    assertTrue(list.body().startsWith("{\"slots\":2,\"used\":1,\"accounts\":[{\"id\":\"" + created), list.body());

    when(families.find(created)).thenReturn(Optional.of(row));
    var removed = send("DELETE", ACCOUNTS + "/" + created, null, access);
    assertEquals(204, removed.statusCode(), removed.body());
    verify(families).markRemoved(eq(created), any());
    verify(accounts).close(eq(created), any());
    verify(notifications).eraseAccount(created);
    verify(ratings).eraseAccount(created);
    verify(favourites).eraseAccount(created);
    verify(partnerFavourites).eraseAccount(created);
  }

  @Test
  void malformedInputIsRefusedBeforeAnAccountIsCreated() throws Exception {
    aHolder();
    String access = token("MEMBER");
    for (String invalid : List.of("{}", "not json", body("\" \"", "\"+12025550101\"", "\"" + OK_PIN + "\""),
        body("\"" + "a".repeat(101) + "\"", "\"+12025550101\"", "\"" + OK_PIN + "\""),
        body("\"Sara\"", "null", "\"" + OK_PIN + "\""), body("\"Sara\"", "\"+12025550101\"", "\"12345\""),
        body("\"Sara\"", "\"+12025550101\"", "\"abcdef\""), body("\"Sara\"", "\"+12025550101\"", "null"),
        "{\"name\":\"Sara\",\"phone\":\"+12025550101\",\"pin\":\"" + OK_PIN + "\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", ACCOUNTS, invalid, access));
    assertError(400, "INVALID_REQUEST", send("DELETE", ACCOUNTS + "/not-a-uuid", null, access));
    verifyNoInteractions(accounts);
    verify(families, never()).insert(any());
  }

  @Test
  void refusedCommandsAnswerTheUniformError() throws Exception {
    aHolder();
    String access = token("MEMBER");
    assertError(404, "FAMILY_ACCOUNT_NOT_FOUND", send("DELETE", ACCOUNTS + "/" + created, null, access));

    when(accounts.create(anyString(), anyString(), anyString())).thenThrow(new FamilyAccounts.PhoneAlreadyRegistered());
    assertError(409, "PHONE_ALREADY_REGISTERED", send("POST", ACCOUNTS, sara(), access));

    var full = new FamilyAccount(UUID.randomUUID(), actor, UUID.randomUUID(), NOW, null);
    when(families.current(actor)).thenReturn(List.of(full, full));
    assertError(409, "FAMILY_SLOTS_FULL", send("POST", ACCOUNTS, sara(), access));

    when(limiter.reserve(anyString(), anyInt(), any())).thenReturn(600L);
    var limited = send("POST", ACCOUNTS, sara(), access);
    assertError(429, "RATE_LIMITED", limited);
    assertEquals("600", limited.headers().firstValue("Retry-After").orElse(""));

    doThrow(new AuthFailure(401, "INVALID_CREDENTIALS")).when(sessions).requireRole(any(), any(), any());
    assertError(401, "INVALID_CREDENTIALS", send("GET", ACCOUNTS, null, access));
    verify(families, never()).insert(any());
  }

  @Test
  void theHolderReadsTheHouseholdSavingsAndPoints() throws Exception {
    aHolder();
    String access = token("MEMBER");
    when(families.current(actor)).thenReturn(List.of(new FamilyAccount(created, actor, UUID.randomUUID(), NOW, null)));
    when(sales.memberTotals(actor)).thenReturn(new long[] {3, 15_000, 75});
    when(sales.buyerTotals(actor, null)).thenReturn(new long[] {1, 5_000});
    when(points.balance(actor)).thenReturn(75L);

    var savings = send("GET", SAVINGS, null, access);
    assertEquals(200, savings.statusCode(), savings.body());
    assertEquals("{\"holder\":true,\"householdSize\":2,\"familySavings\":15000,\"personalSavings\":5000,"
        + "\"purchases\":1,\"items\":[]}", savings.body());
    verify(sessions).requireRole(eq(actor), any(), eq("MEMBER"));

    var balance = send("GET", POINTS, null, access);
    assertEquals(200, balance.statusCode(), balance.body());
    assertEquals("{\"balance\":75,\"frozen\":false}", balance.body());
  }

  @Test
  void aFamilyAccountReadsTheHouseholdTotalAndTheHoldersBalanceOnly() throws Exception {
    String access = token("FAMILY_MEMBER");
    when(families.currentHolder(actor)).thenReturn(Optional.of(holder));
    when(families.current(holder)).thenReturn(List.of(
        new FamilyAccount(actor, holder, UUID.randomUUID(), NOW, null),
        new FamilyAccount(UUID.randomUUID(), holder, UUID.randomUUID(), NOW, null)));
    when(memberships.member(holder)).thenReturn(Optional.of(
        new Member(holder, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(30)))));
    when(sales.memberTotals(holder)).thenReturn(new long[] {3, 15_000, 75});
    when(sales.buyerTotals(holder, actor)).thenReturn(new long[] {2, 10_000});
    when(points.balance(holder)).thenReturn(75L);

    var savings = send("GET", SAVINGS, null, access);
    assertEquals(200, savings.statusCode(), savings.body());
    assertEquals("{\"holder\":false,\"householdSize\":3,\"familySavings\":15000,\"personalSavings\":10000,"
        + "\"purchases\":2,\"items\":[]}", savings.body());
    verify(sessions).requireRole(eq(actor), any(), eq("FAMILY_MEMBER"));
    verify(sales, never()).memberCompletedSales(any(), anyInt(), anyInt());
    verify(sales).buyerCompletedSales(holder, actor, 0, 30);

    var balance = send("GET", POINTS, null, access);
    assertEquals(200, balance.statusCode(), balance.body());
    assertEquals("{\"balance\":75,\"frozen\":false}", balance.body());
    verify(points, never()).balance(actor);
    verify(points, never()).history(any(), anyInt(), anyInt());
  }

  @Test
  void aFamilyAccountShowsAQrCodeOfTheHoldersCardAndAnswersItsOwnCancellations() throws Exception {
    String access = token("FAMILY_MEMBER");
    when(families.currentHolder(actor)).thenReturn(Optional.of(holder));
    when(memberships.memberForUpdate(holder)).thenReturn(Optional.of(
        new Member(holder, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(30)))));
    UUID card = UUID.randomUUID();
    when(memberships.cardOf(holder)).thenReturn(Optional.of(
        new Card(card, "JVXC-SECRET-1234", "batch", CardStatus.ASSIGNED, holder, NOW, NOW, null)));

    var code = send("POST", "/api/v1/member/scan-token", null, access);
    assertEquals(200, code.statusCode(), code.body());
    assertTrue(code.body().startsWith("{\"token\":\"JX2."), code.body());
    verify(memberships).replaceScanToken(any(), eq(holder), eq(card), any(), any(), eq(actor));

    when(memberships.cardOf(holder)).thenReturn(Optional.empty());
    assertError(409, "CARD_NOT_ACTIVE", send("POST", "/api/v1/member/scan-token", null, access));

    var waiting = send("GET", "/api/v1/member/cancellations", null, access);
    assertEquals(200, waiting.statusCode(), waiting.body());
    assertEquals("[]", waiting.body());
    verify(sales).salesAwaitingBuyer(eq(actor), any());
    verify(sales, never()).salesAwaitingMember(any(), any());
    assertError(404, "CANCEL_REQUEST_NOT_FOUND",
        send("POST", "/api/v1/member/cancellations/" + UUID.randomUUID() + "/accept", null, access));
  }

  @Test
  void onlyTheHouseholdUsesTheQrCodeAndCancellationRoutes() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE")) {
      String access = token(role);
      assertError(403, "FORBIDDEN", send("POST", "/api/v1/member/scan-token", null, access));
      assertError(403, "FORBIDDEN", send("GET", "/api/v1/member/cancellations", null, access));
      assertError(403, "FORBIDDEN",
          send("POST", "/api/v1/member/cancellations/" + UUID.randomUUID() + "/reject", null, access));
    }
    verifyNoInteractions(sales, memberships, families);
  }

  @Test
  void aFamilyAccountReadsItsOwnPage() throws Exception {
    for (String role : List.of("MEMBER", "SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE"))
      assertError(403, "FORBIDDEN", send("GET", "/api/v1/member/family-profile", null, token(role)));
    assertEquals(401, send("GET", "/api/v1/member/family-profile", null, null).statusCode());
    verifyNoInteractions(families);

    String access = token("FAMILY_MEMBER");
    assertError(404, "FAMILY_ACCOUNT_NOT_FOUND", send("GET", "/api/v1/member/family-profile", null, access));

    when(families.find(actor)).thenReturn(Optional.of(new FamilyAccount(actor, holder, UUID.randomUUID(), NOW, null)));
    when(memberships.member(holder)).thenReturn(Optional.of(
        new Member(holder, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(30)))));
    when(memberships.plan(planId)).thenReturn(Optional.of(new Plan(planId, "Family", 1900, "SYP", 12, 2, true)));
    when(directory.summaries(any())).thenReturn(Map.of(
        actor, new AccountDirectory.AccountSummary(actor, "Sara", "+12025550101", "ACTIVE", NOW),
        holder, new AccountDirectory.AccountSummary(holder, "Ahmad", "+12025550100", "ACTIVE", NOW)));
    when(sales.pointsByBuyer(eq(holder), any())).thenReturn(Map.of(actor, 120L));
    var page = send("GET", "/api/v1/member/family-profile", null, access);
    assertEquals(200, page.statusCode(), page.body());
    assertTrue(page.body().contains("\"pointsEarned\":120"), "his own points: " + page.body());
    for (String field : List.of("\"id\":\"" + actor + "\"", "\"name\":\"Sara\"", "\"phone\":\"+12025550101\"",
        "\"holderName\":\"Ahmad\"", "\"holderMemberNumber\":\"JVX-000001\"", "\"planName\":\"Family\"",
        "\"state\":\"ACTIVE\"", "\"canShowQr\":false", "\"daysRemaining\":"))
      assertTrue(page.body().contains(field), field + " in " + page.body());
    assertFalse(page.body().contains("+12025550100"), "the holder's phone is not the family account's to read");
    verify(sessions, times(2)).requireRole(eq(actor), any(), eq("FAMILY_MEMBER"));
  }

  @Test
  void theHolderResetsAFamilyPinAndAFamilyAccountChangesItsOwn() throws Exception {
    aHolder();
    String pinPath = ACCOUNTS + "/" + created + "/pin";
    String newPin = "{\"pin\":\"" + OK_PIN_2 + "\"}";
    for (String role : List.of("FAMILY_MEMBER", "ADMIN", "PARTNER"))
      assertError(403, "FORBIDDEN", send("PUT", pinPath, newPin, token(role)));
    assertEquals(401, send("PUT", pinPath, newPin, null).statusCode());

    String access = token("MEMBER");
    for (String invalid : List.of("{}", "{\"pin\":\"12345\"}", "{\"pin\":\"abcdef\"}", "{\"pin\":null}"))
      assertError(400, "INVALID_REQUEST", send("PUT", pinPath, invalid, access));
    assertError(404, "FAMILY_ACCOUNT_NOT_FOUND", send("PUT", pinPath, newPin, access));
    verify(accounts, never()).resetPin(any(), any(), any());

    when(families.find(created)).thenReturn(Optional.of(new FamilyAccount(created, actor, UUID.randomUUID(), NOW, null)));
    var reset = send("PUT", pinPath, newPin, access);
    assertEquals(204, reset.statusCode(), reset.body());
    verify(accounts).resetPin(eq(created), eq(OK_PIN_2), any());

    String change = "{\"currentPin\":\"" + OK_PIN + "\",\"newPin\":\"" + OK_PIN_2 + "\"}";
    for (String role : List.of("ADMIN", "PARTNER_EMPLOYEE"))
      assertError(403, "FORBIDDEN", send("PUT", "/api/v1/account/pin", change, token(role)));
    assertEquals(204, send("PUT", "/api/v1/account/pin", change, token("MEMBER")).statusCode(), "a member changes the own PIN");
    clearInvocations(sessions);
    var changed = send("PUT", "/api/v1/account/pin", change, token("FAMILY_MEMBER"));
    assertEquals(204, changed.statusCode(), changed.body());
    verify(sessions).changeOwnPin(eq(actor), any(), eq(OK_PIN), eq(OK_PIN_2));
  }

  @Test
  void aWeakPinForAFamilyAccountIsItsOwnErrorAnsweredAfterAuthorizationAndBeforeAnyWrite() throws Exception {
    aHolder();
    String weakBody = body("\"Sara\"", "\"+12025550101\"", "\"" + weakPin() + "\"");
    // Authorization first: a caller who may not use the route learns nothing about the PIN.
    assertError(403, "FORBIDDEN", send("POST", ACCOUNTS, weakBody, token("ADMIN")));
    assertEquals(401, send("POST", ACCOUNTS, weakBody, null).statusCode());

    String access = token("MEMBER");
    var made = send("POST", ACCOUNTS, weakBody, access);
    assertError(400, "PIN_TOO_WEAK", made);
    assertFalse(made.body().contains("INVALID_REQUEST"));
    verify(sessions).requireRole(eq(actor), any(), eq("MEMBER"));
    verifyNoInteractions(accounts);
    verify(families, never()).insert(any());

    var reset = send("PUT", ACCOUNTS + "/" + this.created + "/pin", "{\"pin\":\"" + weakPin() + "\"}", access);
    assertError(400, "PIN_TOO_WEAK", reset);
    verify(accounts, never()).resetPin(any(), any(), any());
    verify(families, never()).markRemoved(any(), any());

    // Malformed stays INVALID_REQUEST.
    assertError(400, "INVALID_REQUEST", send("POST", ACCOUNTS,
        body("\"Sara\"", "\"+12025550101\"", "\"" + weakPin().substring(1) + "\""), access));
  }

  @Test
  void anAccountWithoutAHouseholdHasNoSavings() throws Exception {
    assertError(404, "MEMBER_NOT_FOUND", send("GET", SAVINGS, null, token("FAMILY_MEMBER")));
    verify(sales, never()).memberTotals(any());
  }

  @Test
  void theHolderSearchesFiltersAndSortsThePurchasesAndReadsHowManyMatch() throws Exception {
    String path = "/api/v1/member/purchases";
    assertEquals(401, send("GET", path + "?q=x", null, null).statusCode());
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE"))
      assertError(403, "FORBIDDEN", send("GET", path + "?q=x&sort=SAVINGS_DESC", null, token(role)));
    verifyNoInteractions(sales, partnerLookup);

    aHolder();
    String access = token("MEMBER");
    UUID partner = UUID.randomUUID();
    when(partnerLookup.partnersNamed("مطعم")).thenReturn(Set.of(partner));
    when(sales.memberTotals(actor)).thenReturn(new long[] {3, 15_000, 75});
    when(sales.memberMatching(eq(actor), isNull(), any())).thenReturn(2L);
    var page = send("GET", path + "?q=" + URLEncoder.encode(" مطعم ", StandardCharsets.UTF_8)
        + "&from=2026-12-01&to=2026-12-07&sort=AMOUNT_DESC&offset=10&limit=5", null, access);
    assertEquals(200, page.statusCode(), page.body());
    assertEquals("{\"purchases\":3,\"totalSavings\":15000,\"totalPoints\":75,\"items\":[],\"matching\":2}",
        page.body());
    var filter = new PurchaseFilter("مطعم", Set.of(partner), Instant.parse("2026-11-30T21:00:00Z"),
        Instant.parse("2026-12-07T21:00:00Z"), PurchaseSort.AMOUNT_DESC);
    verify(sales).memberSales(actor, null, filter, 10, 5);
    verify(sales).memberMatching(actor, null, filter);
    verify(sessions).requireRole(eq(actor), any(), eq("MEMBER"));

    var plain = send("GET", path, null, access);
    assertEquals(200, plain.statusCode(), plain.body());
    verify(sales).memberSales(actor, null, PurchaseFilter.NONE, 0, 30);

    for (String bad : List.of("q=" + "a".repeat(101), "sort=OLDEST", "sort=newest", "from=2026-02-30",
        "to=08-12-2026", "from=2026-12-08T00:00:00Z"))
      assertError(400, "INVALID_QUERY", send("GET", path + "?" + bad, null, access));
    assertError(400, "INVALID_PERIOD", send("GET", path + "?from=2026-12-08&to=2026-12-07", null, access));
    verify(sales, times(2)).memberSales(any(), any(), any(), anyInt(), anyInt());
  }

  @Test
  void aFamilyAccountSearchesOnlyThePurchasesItsOwnQrCodeStarted() throws Exception {
    String path = "/api/v1/member/purchases";
    String access = token("FAMILY_MEMBER");
    assertError(404, "MEMBER_NOT_FOUND", send("GET", path, null, access));
    verifyNoInteractions(sales);

    when(families.currentHolder(actor)).thenReturn(Optional.of(holder));
    when(families.current(holder)).thenReturn(List.of(new FamilyAccount(actor, holder, UUID.randomUUID(), NOW, null)));
    when(memberships.member(holder)).thenReturn(Optional.of(
        new Member(holder, "JVX-000001", planId, NOW.minus(Duration.ofDays(30)), NOW.plus(Duration.ofDays(30)))));
    when(sales.buyerTotals(holder, actor)).thenReturn(new long[] {2, 10_000, 40});
    when(sales.memberMatching(eq(holder), eq(actor), any())).thenReturn(1L);

    var page = send("GET", path + "?sort=SAVINGS_DESC&from=2026-12-01", null, access);
    assertEquals(200, page.statusCode(), page.body());
    assertEquals("{\"purchases\":2,\"totalSavings\":10000,\"totalPoints\":40,\"items\":[],\"matching\":1}",
        page.body());
    var filter = new PurchaseFilter(null, Set.of(), Instant.parse("2026-11-30T21:00:00Z"), null,
        PurchaseSort.SAVINGS_DESC);
    verify(sales).memberSales(holder, actor, filter, 0, 30);
    verify(sales).memberMatching(holder, actor, filter);
    verify(sales, never()).memberTotals(any());
    verify(sessions, times(2)).requireRole(eq(actor), any(), eq("FAMILY_MEMBER"));
  }
}
