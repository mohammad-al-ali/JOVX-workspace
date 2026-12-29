package com.jovx.api.notifications.service;

import static com.jovx.api.notifications.model.NotificationModels.*;

import com.jovx.api.common.i18n.LocalizedText;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.notifications.api.MemberAudience;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.notifications.dto.NotificationDtos.*;
import com.jovx.api.notifications.model.NotificationModels.*;
import com.jovx.api.notifications.repository.NotificationRepository;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Administration messages (decision 30; user answer 2026-11-22: partners and members): to one partner,
 * every active partner, or every member with a current membership. SUPER_ADMIN or notification.manage.
 * A retried requestId sends nothing twice.
 */
@Service
@Profile("local-postgres")
public class AdminMessageService {
  static final String GRANT = "notification.manage";
  private final NotificationRepository repository;
  private final Notifier notifier;
  private final PartnerLookup partners;
  private final ObjectProvider<MemberAudience> members;
  private final AdministrationAccess admin;
  private final TransactionTemplate tx;
  private final Clock clock;

  public AdminMessageService(NotificationRepository repository, Notifier notifier, PartnerLookup partners,
      ObjectProvider<MemberAudience> members, AdministrationAccess admin,
      @Qualifier("notificationTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.notifier = notifier; this.partners = partners; this.members = members;
    this.admin = admin; this.tx = tx; this.clock = clock;
  }

  /** The original partners-only endpoint (admin app 102/103). */
  public MessageResult send(UUID actor, UUID sid, MessageRequest r) {
    return send(actor, sid, new AudienceMessageRequest(r.requestId(), MessageAudience.PARTNERS, r.partnerId(), r.title(), r.body()));
  }

  public MessageResult send(UUID actor, UUID sid, AudienceMessageRequest r) {
    return tx.execute(s -> {
      admin.require(actor, sid, GRANT);
      repository.lockRequest(r.requestId());
      var earlier = repository.messageRecipients(r.requestId());
      if (earlier.isPresent()) return new MessageResult(earlier.get());
      String title = Rules.clip(r.title(), MAX_TITLE), body = Rules.clip(r.body(), MAX_BODY);
      if (title.isEmpty() || body.isEmpty()) throw new DomainException(Kind.INVALID, "MESSAGE_REQUIRED");
      if (r.audience() == MessageAudience.MEMBERS && r.partnerId() != null)
        throw new DomainException(Kind.INVALID, "INVALID_AUDIENCE");
      Instant now = clock.instant();
      UUID id = UUID.randomUUID();
      List<UUID> accounts = accounts(r.audience(), r.partnerId(), now);
      String kind = r.audience() == MessageAudience.MEMBERS ? Notifier.MEMBER_MESSAGE : Notifier.ADMIN_MESSAGE;
      // Only those it was raised for: none while SUPER_ADMIN keeps the kind switched off.
      int recipients = 0;
      for (var account : accounts)
        if (notifier.notify(account, kind, LocalizedText.literal(title), LocalizedText.literal(body), Map.of("messageId", id.toString()), now)) recipients++;
      repository.insertMessage(id, r.requestId(), r.audience(), r.partnerId(), title, body, recipients, actor, now);
      return new MessageResult(recipients);
    });
  }

  /** Who a message would go to now, in order, so the screen can show the number before anything is sent. */
  private List<UUID> accounts(MessageAudience audience, UUID partnerId, Instant now) {
    var accounts = new ArrayList<UUID>();
    if (audience == MessageAudience.MEMBERS) {
      var members = this.members.getIfAvailable();
      if (members != null) accounts.addAll(members.activeMemberAccounts(now));
    } else {
      List<PartnerLookup.PartnerRef> targets = partnerId != null
          ? List.of(partners.byId(partnerId).orElseThrow(() -> new DomainException(Kind.NOT_FOUND, "PARTNER_NOT_FOUND")))
          : partners.all().stream().filter(PartnerLookup.PartnerRef::active).toList();
      for (var p : targets) partners.ownerAccount(p.id()).ifPresent(accounts::add);
    }
    return accounts;
  }

  /** The number the confirmation shows: every member with a current membership, or every active partner. */
  public AudienceSize audienceSize(UUID actor, UUID sid, MessageAudience audience) {
    return tx.execute(s -> {
      admin.require(actor, sid, GRANT);
      return new AudienceSize(audience, accounts(audience, null, clock.instant()).size());
    });
  }

  public List<SentMessageView> history(UUID actor, UUID sid) {
    return tx.execute(s -> {
      admin.require(actor, sid, GRANT);
      return repository.messages(50).stream().map(SentMessageView::of).toList();
    });
  }

  /** Last 7 days of delivery and events, so administration sees failures without reading logs. */
  public DeliveryStats stats(UUID actor, UUID sid) {
    return tx.execute(s -> {
      admin.require(actor, sid, GRANT);
      Instant since = clock.instant().minus(Duration.ofDays(7));
      var counts = repository.outboxCounts(since);
      var events = repository.eventCounts(since);
      return new DeliveryStats(counts.getOrDefault("SENT", 0L), counts.getOrDefault("PENDING", 0L),
          counts.getOrDefault("SKIPPED", 0L), counts.getOrDefault("FAILED", 0L),
          new EventCounts(events.getOrDefault(EventType.OPENED, 0L), events.getOrDefault(EventType.CLICKED, 0L),
              events.getOrDefault(EventType.DESTINATION_OPENED, 0L)));
    });
  }
}
