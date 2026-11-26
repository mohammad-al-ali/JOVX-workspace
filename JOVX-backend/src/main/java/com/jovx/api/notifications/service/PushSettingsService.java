package com.jovx.api.notifications.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.notifications.dto.NotificationDtos.*;
import com.jovx.api.notifications.model.NotificationModels.*;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.time.LocalTime;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The signed-in member's push switches per category and quiet hours. Both limit pushes only: the inbox
 * keeps everything. The session check locks the account, so a save cannot outlive an account deletion.
 */
@Service
@Profile("local-postgres")
public class PushSettingsService {
  private static final String ROLE = "MEMBER";

  private final NotificationRepository repository;
  private final ActorAccess actors;
  private final TransactionTemplate tx;
  private final Clock clock;

  public PushSettingsService(NotificationRepository repository, ActorAccess actors,
      @Qualifier("notificationTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.actors = actors; this.tx = tx; this.clock = clock;
  }

  public PushSettingsBody read(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, ROLE);
      return PushSettingsBody.of(repository.pushSettings(actor).orElse(PushSettings.DEFAULT));
    });
  }

  /**
   * Replaces all settings; saving the same ones again changes nothing. Pushes waiting for quiet hours to end
   * become due, so the dispatcher applies the new settings to them.
   */
  public PushSettingsBody save(UUID actor, UUID sid, PushSettingsBody r) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, ROLE);
      var q = r.quietHours();
      LocalTime start = LocalTime.parse(q.start()), end = LocalTime.parse(q.end());
      var quiet = new QuietHours(q.enabled(), start, end);
      if (!quiet.acceptableLength()) throw new DomainException(Kind.INVALID, "INVALID_QUIET_HOURS");
      var settings = new PushSettings(r.offers(), r.partners(), r.prizes(), r.store(), r.savings(), r.orders(),
          r.support(), quiet);
      var now = clock.instant();
      repository.savePushSettings(actor, settings, now);
      repository.releaseDeferred(actor, NotificationDispatcher.QUIET_HOURS, now);
      return PushSettingsBody.of(settings);
    });
  }
}
