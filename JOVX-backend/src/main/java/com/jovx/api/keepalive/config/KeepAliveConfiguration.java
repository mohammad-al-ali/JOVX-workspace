package com.jovx.api.keepalive.config;

import com.jovx.api.keepalive.service.KeepAlivePinger;
import java.time.Duration;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.convert.DurationStyle;
import org.springframework.context.annotation.Condition;
import org.springframework.context.annotation.ConditionContext;
import org.springframework.context.annotation.Conditional;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.type.AnnotatedTypeMetadata;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.SchedulingConfigurer;
import org.springframework.scheduling.config.FixedRateTask;
import org.springframework.scheduling.config.ScheduledTaskRegistrar;

/**
 * Registers the self-ping on the application's scheduler. {@code @EnableScheduling} is repeated here
 * (it is idempotent) so the ping does not silently depend on another module's profile-gated
 * configuration.
 *
 * <p>{@code jovx.keep-alive.url} blank (local development, tests, any host that is not Render):
 * this configuration is not created at all. A value that is not an absolute http/https URL, or an
 * unusable interval, logs one WARN at startup and registers nothing.
 */
@Configuration(proxyBeanMethods = false)
@Conditional(KeepAliveConfiguration.UrlConfigured.class)
@EnableScheduling
public class KeepAliveConfiguration implements SchedulingConfigurer {
  private static final Logger log = LoggerFactory.getLogger(KeepAliveConfiguration.class);
  /** Render spins a free instance down after this much idle time; a longer interval cannot help. */
  private static final Duration IDLE_LIMIT = Duration.ofMinutes(15);
  private final Optional<KeepAlivePinger> pinger;
  private final Duration interval;

  KeepAliveConfiguration(
      @Value("${jovx.keep-alive.url:}") String url, @Value("${jovx.keep-alive.interval:13m}") String interval) {
    this.interval = positive(interval);
    var candidate = KeepAlivePinger.forBaseUrl(url);
    if (candidate.isEmpty()) {
      log.warn("Keep-alive is disabled: jovx.keep-alive.url is not an absolute http/https URL");
    } else if (this.interval == null) {
      log.warn("Keep-alive is disabled: jovx.keep-alive.interval must be a positive duration with a unit, such as 13m");
      candidate = Optional.empty();
    } else if (this.interval.compareTo(IDLE_LIMIT) >= 0) {
      log.warn("Keep-alive interval {} is not shorter than the {} idle limit; the instance may still spin down",
          this.interval, IDLE_LIMIT);
    }
    this.pinger = candidate;
  }

  /**
   * Same formats as the other scheduled jobs ("13m", "90s", "PT13M"); null when unusable. A bare
   * number is refused: Spring would read "13" as 13 milliseconds and flood the server with pings.
   */
  private static Duration positive(String value) {
    try {
      String text = value.strip();
      if (text.chars().allMatch(Character::isDigit)) return null;
      Duration parsed = DurationStyle.detectAndParse(text);
      return parsed.isZero() || parsed.isNegative() ? null : parsed;
    } catch (RuntimeException ex) {
      return null;
    }
  }

  /** First ping one interval after startup, then at a fixed rate; the task itself never blocks. */
  @Override
  public void configureTasks(ScheduledTaskRegistrar registrar) {
    pinger.ifPresent(p -> {
      registrar.addFixedRateTask(new FixedRateTask(p::ping, interval, interval));
      log.info("Keep-alive ping every {} to {}", interval, p.target());
    });
  }

  static final class UrlConfigured implements Condition {
    @Override
    public boolean matches(ConditionContext context, AnnotatedTypeMetadata metadata) {
      var environment = context.getEnvironment();
      return environment.getProperty("jovx.keep-alive.enabled", Boolean.class, true)
          && !environment.getProperty("jovx.keep-alive.url", "").isBlank();
    }
  }
}
