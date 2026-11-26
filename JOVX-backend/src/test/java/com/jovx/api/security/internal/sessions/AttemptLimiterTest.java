package com.jovx.api.security.internal.sessions;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.security.RecordedDatabase;
import java.sql.Timestamp;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;

class AttemptLimiterTest {
  private static final Instant NOW = Instant.parse("2026-11-26T09:00:00Z");
  private final RecordedDatabase db = new RecordedDatabase();
  private final AttemptLimiter limiter = new AttemptLimiter(db.source, Clock.fixed(NOW, ZoneOffset.UTC),
      new AuthSettings(Duration.ofHours(1), Duration.ofDays(1), 5, Duration.ofMinutes(15),
          3, Duration.ofMinutes(15), 100, Duration.ofMinutes(1)));

  private void window(int taken, Instant expires) {
    db.rows = sql -> List.<Object[]>of(new Object[] {Timestamp.from(expires), taken});
  }

  /** The PIN reset is limited like login, not like the much looser token routes, in a bucket of its own. */
  @Test
  void thePinResetSharesTheLoginLimitsInItsOwnBucket() {
    window(3, NOW.plusSeconds(60));

    var refused = assertThrows(AuthFailure.class, () -> limiter.consume("recovery", "10.0.0.1"));
    assertEquals(429, refused.status());
    assertEquals("RATE_LIMITED", refused.code());
    assertTrue(refused.retrySeconds() > 0);
    assertDoesNotThrow(() -> limiter.consume("token", "10.0.0.1"));
    assertTrue(db.queries.getFirst().contains(TokenSupport.digest("recovery:10.0.0.1")));
  }

  @Test
  void aPlaceIsTakenAndCommittedUnderTheLimitAndNothingChangesAtIt() {
    window(4, NOW.plusSeconds(60));
    assertEquals(0, limiter.reserve("key", 5, Duration.ofMinutes(15)));
    assertEquals(1, db.writes("SET attempts=attempts+1").size());
    assertEquals("commit", db.log.getLast());
    assertTrue(db.queries.getFirst().contains("FOR UPDATE"));
    assertTrue(db.log.stream().noneMatch(l -> l.contains("[key")), "only the digest is stored");

    db.log.clear();
    window(5, NOW.plusSeconds(60));
    assertEquals(61, limiter.reserve("key", 5, Duration.ofMinutes(15)));
    assertTrue(db.writes("UPDATE identity_auth_rate_limits").isEmpty());
  }

  @Test
  void anEndedWindowStartsOverAndReleaseForgetsIt() {
    window(5, NOW);
    assertEquals(0, limiter.reserve("key", 5, Duration.ofMinutes(15)));
    assertEquals(1, db.writes("attempts=1").size());
    db.log.clear();

    limiter.release("key");

    assertEquals(List.of("DELETE FROM identity_auth_rate_limits WHERE bucket_key=? [" + TokenSupport.digest("key") + "]"),
        db.log);
  }
}
