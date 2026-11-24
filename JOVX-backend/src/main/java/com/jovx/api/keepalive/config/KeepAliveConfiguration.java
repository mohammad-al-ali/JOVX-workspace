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
import org.springframework.scheduling.annotation.SchedulingConfigurer;
import org.springframework.scheduling.config.FixedRateTask;
import org.springframework.scheduling.config.ScheduledTaskRegistrar;

/**
 * Registers the self-ping on the application's existing scheduler (enabled by the notifications
 * module's {@code @EnableScheduling}); this class does not enable scheduling itself.
 *
 * <p>{@code jovx.keep-alive.url} blank (local development, tests, any host that is not Render):
 * this configuration is not created at all. A value that is not an absolute http/https URL, or an
 * unusable interval, logs one WARN at startup and registers nothing.
 */
@Configuration(proxyBeanMethods = false)
@Conditional(KeepAliveConfiguration.UrlConfigured.class)
public class KeepAliveConfiguration implements SchedulingConfigurer {
  private static final Logger log = LoggerFactory.getLogger(KeepAliveConfiguration.class);
  private final Optional<KeepAlivePinger> pinger;
  private final Duration interval;

  KeepAliveConfiguration(
      @Value("${jovx.keep-alive.url:}") String url, @Value("${jovx.keep-alive.interval:13m}") String interval) {
    this.interval = positive(interval);
    var candidate = KeepAlivePinger.forBaseUrl(url);
    if (candidate.isEmpty()) {
      log.warn("Keep-alive is disabled: jovx.keep-alive.url is not an absolute http/https URL");
    } else if (this.interval == null) {
      log.warn("Keep-alive is disabled: jovx.keep-alive.interval must be a positive duration such as 13m");
      candidate = Optional.empty();
    }
    this.pinger = candidate;
  }

  /** Same formats as the other scheduled jobs ("13m", "90s", "PT13M"); null when unusable. */
  private static Duration positive(String value) {
    try {
      Duration parsed = DurationStyle.detectAndParse(value.strip());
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
      return !context.getEnvironment().getProperty("jovx.keep-alive.url", "").isBlank();
    }
  }
}
