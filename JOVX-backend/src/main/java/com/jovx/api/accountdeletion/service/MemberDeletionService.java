package com.jovx.api.accountdeletion.service;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.accountdeletion.dto.AccountDeletionDtos.*;
import com.jovx.api.accountdeletion.model.AccountDeletionModels;
import com.jovx.api.accountdeletion.model.AccountDeletionModels.*;
import com.jovx.api.accountdeletion.repository.AccountDeletionRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.OwnPinVerification;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.Notifier;
import java.time.Clock;
import java.time.temporal.ChronoUnit;
import java.util.Map;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The member's own request. Every command first re-checks the member's session inside its transaction,
 * which also locks the account, so the member's concurrent calls run one after another.
 */
@Service
@Profile("local-postgres")
public class MemberDeletionService {
  private final AccountDeletionRepository repository;
  private final ActorAccess actors;
  private final OwnPinVerification pins;
  private final AdminNotifier admins;
  private final TransactionTemplate tx;
  private final Clock clock;

  public MemberDeletionService(AccountDeletionRepository repository, ActorAccess actors, OwnPinVerification pins,
      AdminNotifier admins, @Qualifier("accountDeletionTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.actors = actors; this.pins = pins; this.admins = admins; this.tx = tx; this.clock = clock;
  }

  public DeletionStatusView latest(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      return new DeletionStatusView(repository.latest(actor).map(DeletionRequestView::of).orElse(null));
    });
  }

  /** Returns the open request when there is one, so a retry creates nothing. The PIN is always checked. */
  public DeletionRequestView request(UUID actor, UUID sid, CreateDeletionRequest body) {
    // Its own transaction, so a wrong attempt is counted although this call fails.
    pins.verifyOwnPin(actor, sid, body.currentPin());
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      var open = repository.open(actor);
      if (open.isPresent()) return DeletionRequestView.of(open.get());
      var request = DeletionRequest.pending(UUID.randomUUID(),
          AccountDeletionModels.requestRef(repository.nextRefNumber()), actor,
          body.source() == null ? Source.APP : body.source(), clock.instant().truncatedTo(ChronoUnit.MICROS));
      repository.insert(request);
      admins.toHolders(DeletionAdministrationService.PERMISSION, null, Notifier.ADMIN_DELETION_REQUESTED,
          LocalizedText.of("notification.admin.deletion-requested.title"),
          LocalizedText.of("notification.admin.deletion-requested.body", request.requestRef()),
          Map.of("requestId", request.id().toString()), request.requestedAt());
      return DeletionRequestView.of(request);
    });
  }

  /** Only while PENDING; repeating it returns the cancelled request. */
  public DeletionRequestView cancel(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      var latest = repository.lockLatest(actor)
          .orElseThrow(() -> new DomainException(Kind.NOT_FOUND, "DELETION_REQUEST_NOT_FOUND"));
      if (latest.status() == Status.CANCELLED) return DeletionRequestView.of(latest);
      if (latest.status() != Status.PENDING)
        throw new DomainException(Kind.CONFLICT, "DELETION_REQUEST_NOT_CANCELLABLE");
      var cancelled = latest.cancelled(clock.instant().truncatedTo(ChronoUnit.MICROS));
      repository.update(cancelled);
      return DeletionRequestView.of(cancelled);
    });
  }
}
