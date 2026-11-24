package com.jovx.api.keepalive.config;

import com.jovx.api.keepalive.service.KeepAlivePinger;
import com.jovx.api.keepalive.service.KeepAliveWindow;
import java.time.Duration;
import java.time.Instant;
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
 * unusable interval or time window, logs one WARN at startup and registers nothing.
 *
 * <p>The ping only fires inside the daily window ({@code jovx.keep-alive.zone}, {@code from},
 * {@code until}; default 07:00-01:00 Damascus time). Outside it the instance is left to idle out,
 * which saves free instance hours. An instance that has already gone to sleep cannot wake itself:
 * the first inbound request after the window opens starts it again, and pings resume from there.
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
  private final KeepAliveWindow window;

  KeepAliveConfiguration(
      @Value("${jovx.keep-alive.url:}") String url,
      @Value("${jovx.keep-alive.interval:13m}") String interval,
      @Value("${jovx.keep-alive.zone:Asia/Damascus}") String zone,
      @Value("${jovx.keep-alive.from:07:00}") String from,
      @Value("${jovx.keep-alive.until:01:00}") String until) {
    this.interval = positive(interval);
    var parsedWindow = KeepAliveWindow.parse(zone, from, until);
    this.window = parsedWindow.orElse(null);
    var candidate = KeepAlivePinger.forBaseUrl(url);
    if (candidate.isEmpty()) {
      log.warn("Keep-alive is disabled: jovx.keep-alive.url is not an absolute http/https URL");
    } else if (this.interval == null) {
      log.warn("Keep-alive is disabled: jovx.keep-alive.interval must be a positive duration with a unit, such as 13m");
      candidate = Optional.empty();
    } else if (parsedWindow.isEmpty()) {
      log.warn("Keep-alive is disabled: jovx.keep-alive.zone/from/until must look like Asia/Damascus, 07:00, 01:00");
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

  /** First tick one interval after startup, then at a fixed rate; the task itself never blocks. */
  @Override
  public void configureTasks(ScheduledTaskRegistrar registrar) {
    pinger.ifPresent(p -> {
      registrar.addFixedRateTask(new FixedRateTask(() -> tick(Instant.now()), interval, interval));
      log.info("Keep-alive ping every {} to {}, only between {}", interval, p.target(), window);
    });
  }

  /** One scheduler tick: pings only when {@code now} falls inside the daily window. */
  void tick(Instant now) {
    pinger.filter(p -> window.contains(now)).ifPresent(KeepAlivePinger::ping);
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
