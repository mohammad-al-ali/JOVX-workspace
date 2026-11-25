package com.jovx.api.acceptance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

import com.jovx.api.mediacleanup.repository.PendingDeletionRepository;
import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.internal.sessions.AuthSessionService;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.io.ByteArrayOutputStream;
import java.net.URI;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.security.interfaces.RSAPrivateKey;
import java.time.Duration;
import java.time.Instant;
import java.util.*;
import javax.imageio.ImageIO;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.*;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.AbstractPlatformTransactionManager;
import org.springframework.transaction.support.DefaultTransactionStatus;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The avatar routes over real HTTP: security filter chain, JWT decoder, method security, multipart parsing,
 * error mapping and the local file store. Without a database: the session lookup, the membership repository
 * and the transaction manager are stand-ins; PartnerJourneyTest covers the real ones.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class MemberAvatarHttpTest {
  static final KeyPair KEYS = keys();
  static final String ISSUER = "https://identity.jovx.test";
  @TempDir static Path images;
  @LocalServerPort int port;
  @MockitoBean AuthSessionService sessions;
  @MockitoBean MembershipRepository repository;
  @MockitoBean PendingDeletionRepository pendingDeletions;
  @TestBean(name = "membershipTransactions", methodName = "noDatabaseTransactions") TransactionTemplate transactions;
  final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  final UUID member = UUID.randomUUID();
  String column;

  /** Spring treats these as real transactions, without a database behind them. */
  static TransactionTemplate noDatabaseTransactions() {
    return new TransactionTemplate(new AbstractPlatformTransactionManager() {
      @Override protected Object doGetTransaction() { return new Object(); }
      @Override protected void doBegin(Object transaction, TransactionDefinition definition) { }
      @Override protected void doCommit(DefaultTransactionStatus status) { }
      @Override protected void doRollback(DefaultTransactionStatus status) { }
    });
  }

  @TestConfiguration
  static class Stub {
    @Bean DataSource identityDataSource() {
      return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/avatar_http_only", "unused", "unused");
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
    Path file = Files.createTempFile("jovx-avatar-", ".pem");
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
    r.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/avatar_http_only");
    r.add("jovx.database.username", () -> "unused");
    r.add("jovx.database.password", () -> "unused");
    r.add("jovx.storage.local-dir", () -> images.toString());
    r.add("jovx.notifications.dispatch-enabled", () -> "false");
    r.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
    r.add("jovx.membership.expiry-reminders-enabled", () -> "false");
    r.add("jovx.storage.cleanup-enabled", () -> "false");
  }

  @BeforeEach
  void aMember() {
    var row = new Member(member, "JVX-000001", UUID.randomUUID(), Instant.now(), Instant.now().plusSeconds(60));
    when(repository.memberForUpdate(member)).thenReturn(Optional.of(row));
    when(repository.avatarKey(member)).thenAnswer(i -> column);
    doAnswer(i -> column = i.getArgument(1)).when(repository).updateAvatarKey(any(), any());
  }

  String token(String role) throws Exception {
    when(sessions.authorities(any())).thenReturn(List.of("ROLE_" + role));
    var now = Instant.now().minusSeconds(5);
    var claims = new JWTClaimsSet.Builder().issuer(ISSUER).audience("jovx-api").subject(member.toString())
        .claim("sid", UUID.randomUUID().toString()).claim("token_use", "access").claim("role", role)
        .jwtID(UUID.randomUUID().toString()).issueTime(Date.from(now)).notBeforeTime(Date.from(now))
        .expirationTime(Date.from(now.plusSeconds(300))).build();
    var jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claims);
    jwt.sign(new RSASSASigner((RSAPrivateKey) KEYS.getPrivate()));
    return jwt.serialize();
  }

  HttpResponse<String> send(HttpRequest.Builder request, String token) throws Exception {
    if (token != null) request.header("Authorization", "Bearer " + token);
    return client.send(request.timeout(Duration.ofSeconds(20)).build(), HttpResponse.BodyHandlers.ofString());
  }

  HttpRequest.Builder request(String path) {
    return HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path));
  }

  HttpResponse<String> upload(String token, byte[] bytes) throws Exception {
    String boundary = "jovx" + UUID.randomUUID();
    var out = new ByteArrayOutputStream();
    out.write(("--" + boundary + "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.bin\"\r\n"
        + "Content-Type: text/html\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
    out.write(bytes);
    out.write(("\r\n--" + boundary + "--\r\n").getBytes(StandardCharsets.US_ASCII));
    return send(request("/api/v1/member/avatar").header("Content-Type", "multipart/form-data; boundary=" + boundary)
        .PUT(HttpRequest.BodyPublishers.ofByteArray(out.toByteArray())), token);
  }

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(32, 32, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  @Test
  void aMemberUploadsAndDeletesTheirOwnPicture() throws Exception {
    String access = token("MEMBER");
    var stored = upload(access, png()); // the declared part type is ignored; the bytes decide
    assertEquals(200, stored.statusCode(), stored.body());
    assertEquals("{\"avatarUrl\":\"/api/v1/public/images/" + column + "\"}", stored.body());
    assertTrue(column.startsWith("avatars/" + member + "/"));
    Path file = images.resolve(column);
    assertTrue(Files.isRegularFile(file));
    String url = "/api/v1/public/images/" + column;
    var picture = send(request(url), null); // public: no token
    assertEquals(200, picture.statusCode());
    assertEquals("image/jpeg", picture.headers().firstValue("Content-Type").orElse(""));

    for (int i = 0; i < 2; i++)
      assertEquals(204, send(request("/api/v1/member/avatar").DELETE(), access).statusCode());
    assertNull(column);
    assertFalse(Files.exists(file));
    String key = file.getParent().getParent().getParent().relativize(file).toString().replace('\\', '/');
    verify(pendingDeletions).add(eq(key), any());
    verify(pendingDeletions).remove(key);
    assertEquals(404, send(request(url), null).statusCode());
  }

  @Test
  void onlySignedInMembersReachThePictureRoutes() throws Exception {
    assertEquals(401, upload(null, png()).statusCode());
    assertEquals(401, send(request("/api/v1/member/avatar").DELETE(), null).statusCode());
    for (String role : List.of("PARTNER", "ADMIN", "SUPER_ADMIN")) {
      String access = token(role);
      assertEquals(403, upload(access, png()).statusCode(), role);
      assertEquals(403, send(request("/api/v1/member/avatar").DELETE(), access).statusCode(), role);
    }
    verifyNoInteractions(repository);
  }

  @Test
  void onlyServerGeneratedAvatarKeysAreServedPublicly() throws Exception {
    assertEquals(404, send(request("/api/v1/public/images/avatars/" + member + "/missing.jpg"), null).statusCode());
    // The permit rule covers two segments under products or avatars only.
    assertEquals(401, send(request("/api/v1/public/images/other/" + member + "/a.jpg"), null).statusCode());
    assertEquals(401, send(request("/api/v1/public/images/avatars/" + member + "/a/b.jpg"), null).statusCode());
    assertEquals(401, send(request("/api/v1/public/images/avatars/" + member + "/a.jpg")
        .DELETE(), null).statusCode());
  }

  @Test
  void aBadImageAnswersTheUniformError() throws Exception {
    var refused = upload(token("MEMBER"), "<html>".getBytes(StandardCharsets.US_ASCII));
    assertEquals(400, refused.statusCode());
    assertEquals("{\"code\":\"IMAGE_TYPE_NOT_ALLOWED\",\"status\":400}", refused.body());
  }

  /** Above spring.servlet.multipart.max-file-size, so the request never reaches a controller. */
  @Test
  void aRequestOverTheMultipartLimitAnswersTheUniformError() throws Exception {
    var refused = upload(token("MEMBER"), new byte[5 * 1024 * 1024 + 1]);
    assertEquals(413, refused.statusCode(), refused.body());
    assertEquals("{\"code\":\"IMAGE_TOO_LARGE\",\"status\":413}", refused.body());
    verifyNoInteractions(repository);
  }
}
