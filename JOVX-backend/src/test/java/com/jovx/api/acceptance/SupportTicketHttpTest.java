package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.AdminAudience;
import com.jovx.api.notifications.model.NotificationModels.Audience;
import com.jovx.api.notifications.model.NotificationModels.EventSetting;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.partners.repository.PartnerLookupRepository;
import com.jovx.api.security.api.ErasedAccounts;
import com.jovx.api.security.api.MemberAccountErasure;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.jovx.api.support.model.SupportModels.*;
import com.jovx.api.support.repository.SupportRepository;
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
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The support routes over real HTTP: security filter chain, JWT decoder, method security, bean validation,
 * error mapping and JSON shapes. Without a database: the session service, the repositories and the
 * transaction manager are stand-ins; PartnerJourneyTest covers the real ones.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class SupportTicketHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  static final String MEMBER = "/api/v1/member/support/tickets";
  static final String ADMIN = "/api/v1/admin/support/tickets";
  static final Instant AT = Instant.parse("2026-11-25T09:00:00Z");
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean SupportRepository repository;
  @MockitoBean MembershipRepository memberships;
  /** Nobody on the staff holds a grant in these tests: no staff notice is raised. */
  @MockitoBean AdminAudience admins;
  /** The customer of these tickets owns no partner; reading that needs a real database. */
  @MockitoBean PartnerLookupRepository partners;
  @MockitoBean NotificationRepository notifications;
  /** One bean implements both ports; locking the account needs a real database. */
  @MockitoBean(extraInterfaces = MemberAccountErasure.class) ErasedAccounts erased;
  @TestBean(name = "supportTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID actor = UUID.randomUUID();
  final Ticket ticket = new Ticket(UUID.randomUUID(), actor, "Card", Status.WAITING_MEMBER, AT, AT, AT, null);
  final String create = "{\"requestId\":\"" + UUID.randomUUID() + "\",\"subject\":\"Card\",\"body\":\"Hello\"}";
  final String reply = "{\"requestId\":\"" + UUID.randomUUID() + "\",\"body\":\"Hello\"}";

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
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/support_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-support-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/support_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  @BeforeEach
  void aMemberWithATicket() {
    when(memberships.member(actor))
        .thenReturn(Optional.of(new Member(actor, "JVX-000001", UUID.randomUUID(), AT, AT.plusSeconds(60))));
    when(repository.ticket(ticket.id())).thenReturn(Optional.of(ticket));
    when(repository.lockTicket(ticket.id())).thenReturn(Optional.of(ticket));
    // Switched off, so the notifier stops after looking the kind up: delivery needs a real database.
    when(notifications.setting("SUPPORT_REPLY"))
        .thenReturn(Optional.of(new EventSetting("SUPPORT_REPLY", Audience.MEMBER, false)));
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

  static void assertContains(HttpResponse<String> response, String... fragments) {
    for (String fragment : fragments)
      assertTrue(response.body().contains(fragment), fragment + " in " + response.body());
  }

  List<HttpResponse<String>> memberCalls(String token) throws Exception {
    String one = MEMBER + "/" + ticket.id();
    return List.of(send("GET", MEMBER, null, token), send("POST", MEMBER, create, token), send("GET", one, null, token),
        send("POST", one + "/messages", reply, token), send("POST", one + "/read", null, token),
        send("POST", one + "/closure", null, token));
  }

  List<HttpResponse<String>> adminCalls(String token) throws Exception {
    String one = ADMIN + "/" + ticket.id();
    return List.of(send("GET", ADMIN, null, token), send("GET", one, null, token),
        send("POST", one + "/messages", reply, token), send("POST", one + "/read", null, token),
        send("POST", one + "/closure", null, token), send("POST", one + "/reopening", null, token));
  }

  @Test
  void everyRouteNeedsASession() throws Exception {
    for (var response : memberCalls(null)) assertStatus(401, response);
    for (var response : adminCalls(null)) assertStatus(401, response);
    verifyNoInteractions(repository, memberships, notifications);
  }

  @Test
  void onlyAMemberUsesTheMemberRoutes() throws Exception {
    for (String role : List.of("SUPER_ADMIN", "ADMIN", "PARTNER", "PARTNER_EMPLOYEE", "ADMIN_EMPLOYEE")) {
      for (var response : memberCalls(token(role, "support.manage"))) assertStatus(403, response);
    }
    verifyNoInteractions(repository, memberships, notifications);
  }

  @Test
  void administrationRoutesNeedTheSupportPermission() throws Exception {
    for (String role : List.of("MEMBER", "PARTNER", "ADMIN", "ADMIN_EMPLOYEE")) {
      for (var response : adminCalls(token(role, "member.manage", "account.deletion.manage")))
        assertStatus(403, response);
    }
    verifyNoInteractions(repository, memberships, notifications);
  }

  @Test
  void theMemberListsOpensReadsAnswersAndCloses() throws Exception {
    String access = token("MEMBER");
    String one = MEMBER + "/" + ticket.id();
    when(repository.memberTickets(actor, 50, 0)).thenReturn(List.of(new ListedTicket(ticket, 1)));
    var list = send("GET", MEMBER, null, access);
    assertStatus(200, list);
    assertEquals("[{\"id\":\"" + ticket.id() + "\",\"subject\":\"Card\",\"status\":\"WAITING_MEMBER\","
        + "\"createdAt\":\"2026-11-25T09:00:00Z\",\"lastMessageAt\":\"2026-11-25T09:00:00Z\",\"unreadCount\":1}]",
        list.body());
    assertEquals("no-store", list.headers().firstValue("Cache-Control").orElse(""));

    var created = send("POST", MEMBER, create, access);
    assertStatus(201, created);
    assertContains(created, "\"ticket\":{", "\"status\":\"WAITING_SUPPORT\"", "\"closedAt\":null", "\"message\":{",
        "\"senderType\":\"MEMBER\"", "\"body\":\"Hello\"", "\"readByMemberAt\":null", "\"readByAdminAt\":null");
    // The service re-checks the stored account and session inside each transaction.
    verify(sessions, times(2)).requireRole(eq(actor), any(), eq("MEMBER"));

    var detail = send("GET", one, null, access);
    assertStatus(200, detail);
    assertContains(detail, "\"ticket\":{\"id\":\"" + ticket.id(), "\"messages\":[]", "\"hasMore\":false",
        "\"updatedAt\":\"", "\"closedAt\":null");
    verify(repository, never()).markReadByMember(any(), anyLong(), any());

    var answered = send("POST", one + "/messages", reply, access);
    assertStatus(201, answered);
    assertContains(answered, "\"status\":\"WAITING_SUPPORT\"", "\"senderType\":\"MEMBER\"");

    var read = send("POST", one + "/read", null, access);
    assertStatus(204, read);
    verify(repository).markReadByMember(eq(ticket.id()), eq(Long.MAX_VALUE), any());
    UUID shown = UUID.randomUUID();
    when(repository.position(ticket.id(), shown)).thenReturn(Optional.of(5L));
    when(repository.writtenAt(ticket.id(), shown)).thenReturn(Optional.of(AT));
    assertStatus(204, send("POST", one + "/read?upToMessageId=" + shown, null, access));
    verify(repository).markReadByMember(eq(ticket.id()), eq(5L), any());
    verify(notifications).markSupportRepliesRead(eq(actor), eq(ticket.id()), eq(AT), any());
    assertError(400, "INVALID_REQUEST",
        send("POST", one + "/read?upToMessageId=" + UUID.randomUUID(), null, access));

    var closed = send("POST", one + "/closure", null, access);
    assertStatus(200, closed);
    assertContains(closed, "\"status\":\"CLOSED\"", "\"closedAt\":\"");
    // The member's own commands notify nobody; reading without upToMessageId reads every reply notice.
    verify(notifications).markSupportRepliesRead(eq(actor), eq(ticket.id()), isNull(), any());
    verifyNoMoreInteractions(notifications);
  }

  @Test
  void memberRefusalsAnswerTheUniformError() throws Exception {
    String access = token("MEMBER");
    String one = MEMBER + "/" + ticket.id();
    String request = "{\"requestId\":\"" + UUID.randomUUID() + "\",";
    for (String invalid : List.of("{}", "not json", "{\"subject\":\"a\",\"body\":\"b\"}",
        "{\"requestId\":\"1\",\"subject\":\"a\",\"body\":\"b\"}", request + "\"subject\":\" \",\"body\":\"b\"}",
        request + "\"subject\":\"a\"}",
        request + "\"subject\":\"a\",\"body\":\"" + "b".repeat(8001) + "\"}"))
      assertError(400, "INVALID_REQUEST", send("POST", MEMBER, invalid, access));
    for (String invalid : List.of("{}", "{\"body\":\"b\"}", request + "\"body\":\"  \"}"))
      assertError(400, "INVALID_REQUEST", send("POST", one + "/messages", invalid, access));
    assertError(400, "SUPPORT_SUBJECT_INVALID",
        send("POST", MEMBER, request + "\"subject\":\"a\\nb\",\"body\":\"b\"}", access));
    for (String subject : List.of("a".repeat(121), "a\\u2028b", "a\\u202eb"))
      assertError(400, "SUPPORT_SUBJECT_INVALID",
          send("POST", MEMBER, request + "\"subject\":\"" + subject + "\",\"body\":\"b\"}", access));
    assertError(400, "SUPPORT_MESSAGE_INVALID",
        send("POST", MEMBER, request + "\"subject\":\"a\",\"body\":\"b\\u0000\"}", access));
    assertError(400, "SUPPORT_MESSAGE_INVALID",
        send("POST", one + "/messages", request + "\"body\":\"" + "b".repeat(4001) + "\"}", access));
    assertError(400, "INVALID_REQUEST", send("GET", one + "?before=" + UUID.randomUUID(), null, access));
    verify(repository, never()).insert(any(Message.class));

    when(repository.openTickets(actor)).thenReturn(3);
    assertError(409, "SUPPORT_TICKET_LIMIT_REACHED", send("POST", MEMBER, create, access));
    when(repository.openTickets(actor)).thenReturn(0);
    when(repository.memberMessagesSince(eq(actor), any())).thenReturn(20);
    assertError(409, "SUPPORT_MESSAGE_LIMIT_REACHED", send("POST", MEMBER, create, access));
    when(repository.lockTicket(ticket.id())).thenReturn(Optional.of(ticket.close(AT)));
    assertError(409, "SUPPORT_TICKET_CLOSED", send("POST", one + "/messages", reply, access));
    when(repository.messageByRequest(any())).thenReturn(Optional.of(
        Message.written(ticket.id(), UUID.randomUUID(), false, SenderType.MEMBER, actor, "different", AT)));
    assertError(409, "REQUEST_ID_REUSED", send("POST", one + "/messages", reply, access));

    // Another member's ticket and a ticket that does not exist answer alike.
    var foreign = new Ticket(ticket.id(), UUID.randomUUID(), "s", Status.WAITING_MEMBER, AT, AT, AT, null);
    when(repository.ticket(ticket.id())).thenReturn(Optional.of(foreign));
    when(repository.lockTicket(ticket.id())).thenReturn(Optional.of(foreign));
    for (String path : List.of(one, MEMBER + "/" + UUID.randomUUID())) {
      assertError(404, "SUPPORT_TICKET_NOT_FOUND", send("GET", path, null, access));
      assertError(404, "SUPPORT_TICKET_NOT_FOUND", send("POST", path + "/messages", reply, access));
      assertError(404, "SUPPORT_TICKET_NOT_FOUND", send("POST", path + "/read", null, access));
      assertError(404, "SUPPORT_TICKET_NOT_FOUND", send("POST", path + "/closure", null, access));
    }
    verify(repository, never()).insert(any(Message.class));
    verify(repository, never()).markReadByMember(any(), anyLong(), any());
    verify(repository, never()).update(any());
  }

  @Test
  void aSuperAdminOrAGrantedAdminAnswersTickets() throws Exception {
    when(repository.allTickets(null, 50, 0)).thenReturn(List.of(new ListedTicket(ticket, 2)));
    String one = ADMIN + "/" + ticket.id();
    for (String access : List.of(token("SUPER_ADMIN"), token("ADMIN", "support.manage"))) {
      clearInvocations(sessions);
      var list = send("GET", ADMIN, null, access);
      assertStatus(200, list);
      // No membership summary is stubbed for the list, so the live member facts are null but present.
      assertContains(list, "\"unreadCount\":2", "\"memberId\":\"" + actor + "\"", "\"memberNumber\":",
          "\"memberName\":null", "\"memberPhone\":null");
      var detail = send("GET", one, null, access);
      assertStatus(200, detail);
      assertContains(detail, "\"memberId\":\"" + actor + "\"", "\"messages\":[]", "\"hasMore\":false");
      assertStatus(201, send("POST", one + "/messages", reply, access));
      assertStatus(204, send("POST", one + "/read", null, access));
      var closed = send("POST", one + "/closure", null, access);
      assertStatus(200, closed);
      assertContains(closed, "\"status\":\"CLOSED\"");
      var reopened = send("POST", one + "/reopening", null, access);
      assertStatus(200, reopened);
      assertContains(reopened, "\"status\":\"WAITING_MEMBER\"", "\"closedAt\":null");
      // The service re-checks the stored account and session inside its transaction.
      verify(sessions, times(6)).require(eq(actor), any(), eq("support.manage"));
    }
    verify(repository, times(2)).markReadByAdmin(eq(ticket.id()), eq(Long.MAX_VALUE), any());
    verify(notifications, times(2)).setting("SUPPORT_REPLY");
    verify(notifications, never()).insert(any());
  }

  @Test
  void refusedAdministrationAnswersTheUniformError() throws Exception {
    String access = token("SUPER_ADMIN");
    String one = ADMIN + "/" + ticket.id();
    assertError(400, "INVALID_REQUEST", send("GET", ADMIN + "?status=open", null, access));
    assertError(400, "INVALID_REQUEST", send("POST", one + "/messages", "{\"body\":\"b\"}", access));
    when(repository.lockTicket(ticket.id())).thenReturn(Optional.of(ticket.close(AT)));
    assertError(409, "SUPPORT_TICKET_CLOSED", send("POST", one + "/messages", reply, access));
    when(repository.openTickets(actor)).thenReturn(3);
    assertError(409, "SUPPORT_TICKET_LIMIT_REACHED", send("POST", one + "/reopening", null, access));
    assertError(404, "SUPPORT_TICKET_NOT_FOUND", send("GET", ADMIN + "/" + UUID.randomUUID(), null, access));
    verify(repository, never()).insert(any(Message.class));
    verify(repository, never()).update(any());
    verifyNoInteractions(notifications);
  }
}
