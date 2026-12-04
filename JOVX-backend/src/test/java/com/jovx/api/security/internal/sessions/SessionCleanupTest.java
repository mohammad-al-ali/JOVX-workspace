package com.jovx.api.security.internal.sessions;

import static org.junit.jupiter.api.Assertions.*;

import java.time.Clock;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.boot.context.properties.bind.Binder;
import org.springframework.boot.context.properties.source.MapConfigurationPropertySource;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** Needs no database. */
class SessionCleanupTest {
    private final DriverManagerDataSource unused = new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/none");

    @Test void theRetentionMustExceedTheOfflineCodeValidityByADay() {
        var refused = assertThrows(IllegalArgumentException.class,
            () -> new SessionCleanup(unused, Clock.systemUTC(), Duration.ofDays(7), Duration.ofDays(7), true));
        assertTrue(refused.getMessage().contains("offline card code validity"));
        assertThrows(IllegalArgumentException.class,
            () -> new SessionCleanup(unused, Clock.systemUTC(), Duration.ofDays(30), Duration.ofDays(60), true), "a raised validity is caught");
        assertThrows(IllegalArgumentException.class, () -> new SessionCleanup(unused, Clock.systemUTC(), null, Duration.ofDays(7), true));
        assertDoesNotThrow(() -> new SessionCleanup(unused, Clock.systemUTC(), Duration.ofDays(8), Duration.ofDays(7), true));
    }

    @Test void withNoSettingsTheCleanupIsOnWithThirtyDays() {
        var bound = new Binder(new MapConfigurationPropertySource())
            .bindOrCreate("jovx.security.sessions.cleanup", SessionCleanupSettings.class);
        assertTrue(bound.enabled());
        assertEquals(Duration.ofDays(30), bound.retention());
    }
}
