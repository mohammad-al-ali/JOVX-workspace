package com.jovx.api.security.internal.sessions;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.security.RecordedDatabase;
import java.sql.Timestamp;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;

class AttemptLimiterTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");

  /** The PIN reset is limited like login, not like the much looser token routes, in a bucket of its own. */
  @Test
  void thePinResetSharesTheLoginLimitsInItsOwnBucket() {
    var db = new RecordedDatabase();
    db.rows = sql -> List.<Object[]>of(new Object[] {Timestamp.from(NOW.plusSeconds(60)), 3});
    var settings = new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
        3, Duration.ofMinutes(15), 100, Duration.ofMinutes(1));
    var limiter = new AttemptLimiter(db.source, Clock.fixed(NOW, ZoneOffset.UTC), settings);

    var refused = assertThrows(AuthFailure.class, () -> limiter.consume("recovery", "10.0.0.1"));
    assertEquals(429, refused.status());
    assertEquals("RATE_LIMITED", refused.code());
    assertTrue(refused.retrySeconds() > 0);
    assertDoesNotThrow(() -> limiter.consume("token", "10.0.0.1"));
    assertTrue(db.queries.getFirst().contains(TokenSupport.digest("recovery:10.0.0.1")));
  }
}
