package com.jovx.api.ads.service;

import com.jovx.api.ads.repository.AdsRepository;
import java.time.Clock;
import java.time.Duration;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

/**
 * Daily at 04:30 Damascus: forgets event ids older than {@link #RETENTION}. Only the deduplication of retried events
 * needs them, and a mobile retry never comes that late; the daily counts are kept.
 */
@Service
@Profile("local-postgres")
public class AdEventReceiptCleanup {
  static final Duration RETENTION = Duration.ofDays(2);
  private static final Logger LOG = LoggerFactory.getLogger(AdEventReceiptCleanup.class);
  private final AdsRepository repository;
  private final Clock clock;
  private final boolean enabled;

  public AdEventReceiptCleanup(AdsRepository repository, Clock clock,
      @Value("${jovx.ads.receipt-cleanup-enabled:true}") boolean enabled) {
    this.repository = repository;
    this.clock = clock;
    this.enabled = enabled;
  }

  @Scheduled(cron = "0 30 4 * * *", zone = "Asia/Damascus")
  void daily() {
    if (!enabled) return;
    try {
      purge();
    } catch (RuntimeException e) {
      LOG.warn("Ad event receipt cleanup failed; it runs again tomorrow", e);
    }
  }

  /** Returns how many ids were removed. */
  public int purge() {
    return repository.deleteReceiptsBefore(clock.instant().minus(RETENTION));
  }
}
