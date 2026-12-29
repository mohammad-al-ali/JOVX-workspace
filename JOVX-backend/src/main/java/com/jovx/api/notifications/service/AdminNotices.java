package com.jovx.api.notifications.service;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.security.api.AdminAudience;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

@Service
@Profile("local-postgres")
class AdminNotices implements AdminNotifier {
  private static final Logger log = LoggerFactory.getLogger(AdminNotices.class);
  private final AdminAudience audience;
  private final Notifier notifier;
  private final TransactionTemplate own;

  AdminNotices(AdminAudience audience, Notifier notifier, @Qualifier("notificationTransactions") TransactionTemplate tx) {
    this.audience = audience; this.notifier = notifier;
    own = new TransactionTemplate(tx.getTransactionManager());
    own.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
  }

  @Override
  public void toHolders(String permission, UUID except, String kind, LocalizedText title, LocalizedText body,
      Map<String, String> data, Instant now) {
    Runnable raise = () -> raise(permission, except, kind, title, body, data, now);
    if (!TransactionSynchronizationManager.isSynchronizationActive()) {
      raise.run();
      return;
    }
    TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
      @Override public void afterCommit() { raise.run(); }
    });
  }

  private void raise(String permission, UUID except, String kind, LocalizedText title, LocalizedText body,
      Map<String, String> data, Instant now) {
    java.util.List<UUID> holders;
    try {
      holders = own.execute(s -> audience.holding(permission));
    } catch (RuntimeException e) {
      log.warn("Staff notice {} not raised: the audience could not be read", kind, e);
      return;
    }
    if (holders == null) return;
    for (UUID account : holders) {
      if (account.equals(except)) continue;
      try {
        own.executeWithoutResult(s -> notifier.notify(account, kind, title, body, data, now));
      } catch (RuntimeException e) {
        log.warn("Staff notice {} not raised for one administrator", kind, e);
      }
    }
  }
}
