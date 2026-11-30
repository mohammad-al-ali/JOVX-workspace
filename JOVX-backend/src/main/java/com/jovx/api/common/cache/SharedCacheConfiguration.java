package com.jovx.api.common.cache;

import java.time.Clock;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

/** The shared cache is Redis when REDIS_URL is set; otherwise it is off and everything is computed directly. */
@Configuration(proxyBeanMethods = false)
@Profile("local-postgres")
public class SharedCacheConfiguration {
  @Bean // RedisSharedCache is closed on shutdown (AutoCloseable)
  SharedCache sharedCache(@Value("${jovx.cache.redis-url:}") String url, Clock clock) {
    if (url.isBlank()) {
      LoggerFactory.getLogger(SharedCacheConfiguration.class).info("Shared cache is off: REDIS_URL is not set");
      return new SharedCache.Off();
    }
    return new RedisSharedCache(url.strip(), clock);
  }
}
