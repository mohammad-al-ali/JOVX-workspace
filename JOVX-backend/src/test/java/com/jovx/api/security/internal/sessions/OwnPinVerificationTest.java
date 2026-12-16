package com.jovx.api.security.internal.sessions;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

import com.jovx.api.security.api.LoginEligibility;
import java.sql.*;
import java.time.*;
import java.util.*;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * The PIN check before a sensitive action, over a recorded JDBC connection: what is written, and that it
 * is committed even when the call is refused.
 */
class OwnPinVerificationTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");
  private static final String HASH = "{bcrypt}stored";

  private final UUID account = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  /** Statements, parameters and transaction outcomes in order. */
  private final List<String> log = new ArrayList<>();
  private final PasswordEncoder pins = mock(PasswordEncoder.class);
  private int failed;
  private Instant lockedUntil;
  private Instant revoked;
  private AuthSessionService service;
  private Connection connection;

  @BeforeEach
  void aSignedInMember() throws SQLException {
    var source = mock(DataSource.class);
    connection = mock(Connection.class);
    // Both asked for when a parameter is null.
    var metadata = mock(DatabaseMetaData.class);
    when(metadata.getDriverName()).thenReturn("PostgreSQL JDBC Driver");
    when(connection.getMetaData()).thenReturn(metadata);
    when(source.getConnection()).thenReturn(connection);
    when(connection.getAutoCommit()).thenReturn(true);
    doAnswer(i -> log.add("commit")).when(connection).commit();
    doAnswer(i -> log.add("rollback")).when(connection).rollback();
    when(connection.prepareStatement(anyString())).thenAnswer(i -> statement(i.getArgument(0)));
    when(pins.matches("048291", HASH)).thenReturn(true);
    LoginEligibility members = new LoginEligibility() {
      public boolean supports(String role) { return "MEMBER".equals(role); }
      public boolean allowed(UUID id, String role) { return true; }
    };
    var settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
        10, Duration.ofMinutes(1), 10, Duration.ofMinutes(1));
    service = new AuthSessionService(source, mock(AuthenticationManager.class), mock(JwtEncoder.class), "issuer",
        "audience", Clock.fixed(NOW, ZoneOffset.UTC), settings, List.of(members), List.of(), pins, List.of());
  }

  private PreparedStatement statement(String sql) throws SQLException {
    var statement = mock(PreparedStatement.class);
    when(statement.getConnection()).thenReturn(connection);
    when(statement.getParameterMetaData()).thenReturn(mock(ParameterMetaData.class));
    var parameters = new TreeMap<Integer, Object>();
    doAnswer(i -> parameters.put(i.getArgument(0), i.getArgument(1))).when(statement)
        .setString(org.mockito.ArgumentMatchers.anyInt(), anyString());
    doAnswer(i -> parameters.put(i.getArgument(0), i.getArgument(1))).when(statement)
        .setObject(org.mockito.ArgumentMatchers.anyInt(), org.mockito.ArgumentMatchers.any());
    when(statement.executeUpdate()).thenAnswer(i -> {
      log.add(sql + " " + parameters.values());
      return 1;
    });
    when(statement.executeQuery()).thenAnswer(i -> rows(sql));
    return statement;
  }

  private ResultSet rows(String sql) throws SQLException {
    var row = mock(ResultSet.class);
    if (sql.contains("FROM users a")) {
      when(row.next()).thenReturn(true, false);
      when(row.getString(1)).thenReturn(account.toString());
      when(row.getString(2)).thenReturn("+12025550100");
      when(row.getString(3)).thenReturn("MEMBER");
      when(row.getString(4)).thenReturn("ACTIVE");
      when(row.getInt(5)).thenReturn(failed);
      when(row.getTimestamp(6)).thenReturn(lockedUntil == null ? null : Timestamp.from(lockedUntil));
      when(row.getString(7)).thenReturn(HASH);
    } else if (sql.contains("FROM identity_sessions")) {
      when(row.next()).thenReturn(true, false);
      when(row.getString(1)).thenReturn(session.toString());
      when(row.getString(2)).thenReturn(account.toString());
      when(row.getString(3)).thenReturn(TokenSupport.digest(HASH));
      when(row.getTimestamp(4)).thenReturn(Timestamp.from(NOW.plusSeconds(3600)));
      when(row.getTimestamp(5)).thenReturn(revoked == null ? null : Timestamp.from(revoked));
    }
    return row;
  }

  private AuthFailure refused(String pin) {
    return assertThrows(AuthFailure.class, () -> service.verifyOwnPin(account, session, pin));
  }

  private String counterWrite() {
    return log.stream().filter(l -> l.startsWith("UPDATE users SET failed_pin_attempts")).findFirst().orElseThrow();
  }

  @Test
  void aWrongPinIsCountedAuditedAndCommittedBeforeTheRefusal() {
    failed = 1;
    var failure = refused("000000");
    assertEquals(400, failure.status());
    assertEquals("CURRENT_PIN_INCORRECT", failure.code());
    assertTrue(counterWrite().contains("failed_pin_attempts=?"));
    assertTrue(counterWrite().contains("[2"), counterWrite());
    assertTrue(log.stream().anyMatch(l -> l.contains("identity_auth_events") && l.contains("PIN_VERIFY_FAILURE")));
    assertEquals("commit", log.getLast());
    assertFalse(log.contains("rollback"));
  }

  @Test
  void theLastAllowedAttemptLocksTheAccount() {
    failed = 4;
    var failure = refused("000000");
    assertEquals(423, failure.status());
    assertEquals("ACCOUNT_LOCKED", failure.code());
    assertTrue(failure.retrySeconds() > 0);
    assertTrue(log.stream().anyMatch(l -> l.contains("PIN_VERIFY_LOCKED")));
    assertEquals("commit", log.getLast());
  }

  @Test
  void aLockedAccountCannotProceedEvenWithTheRightPin() {
    lockedUntil = NOW.plusSeconds(60);
    var failure = refused("048291");
    assertEquals("ACCOUNT_LOCKED", failure.code());
    verify(pins, never()).matches(org.mockito.ArgumentMatchers.any(), anyString());
    assertEquals(List.of("commit"), log);
  }

  @Test
  void theRightPinResetsTheCounter() {
    failed = 3;
    service.verifyOwnPin(account, session, "048291");
    assertTrue(log.getFirst().startsWith("UPDATE users SET failed_pin_attempts=0,locked_until=NULL"), log.toString());
    assertEquals("commit", log.getLast());
  }

  @Test
  void aRevokedSessionIsRefusedWithoutCheckingOrCounting() {
    revoked = NOW.minusSeconds(1);
    assertEquals("INVALID_CREDENTIALS", refused("000000").code());
    verify(pins, never()).matches(org.mockito.ArgumentMatchers.any(), anyString());
    assertEquals(List.of("commit"), log);
  }

  @Test
  void joiningACallersTransactionIsRefusedBecauseTheCounterCouldRollBack() {
    TransactionSynchronizationManager.setActualTransactionActive(true);
    try {
      assertThrows(IllegalStateException.class, () -> service.verifyOwnPin(account, session, "048291"));
    } finally {
      TransactionSynchronizationManager.setActualTransactionActive(false);
    }
    assertTrue(log.isEmpty());
  }
}
