package com.jovx.api.support.service;

import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.SupportReplyReads;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.support.repository.SupportRepository;
import java.time.Clock;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The partner owner's own tickets. Employees have none: the answer's notification goes to the owner only
 * (decision 31). A suspended partner still reaches customer service.
 */
@Service
@Profile("local-postgres")
public class PartnerSupportService extends OwnTicketService {
  private final PartnerLookup partners;

  public PartnerSupportService(SupportRepository repository, ActorAccess actors, PartnerLookup partners,
      SupportReplyReads replyNotices, AdminNotifier admins,
      @Qualifier("supportTransactions") TransactionTemplate tx, Clock clock) {
    super("PARTNER", "رسالة جديدة من شريك", repository, actors, replyNotices, admins, tx, clock);
    this.partners = partners;
  }

  @Override
  boolean hold(UUID actor) {
    return partners.ownedBy(actor).isPresent();
  }
}
