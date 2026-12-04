package com.jovx.api.security.internal.sessions;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/** Removal of ended sign-ins (owner decisions 2026-12-03: kept 30 days after their end, daily at 04:00 Damascus). */
@ConfigurationProperties("jovx.security.sessions.cleanup")
public record SessionCleanupSettings(@DefaultValue("true") boolean enabled, @DefaultValue("30d") Duration retention) { }
