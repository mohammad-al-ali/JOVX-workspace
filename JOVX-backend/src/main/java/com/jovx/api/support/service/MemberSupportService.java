package com.jovx.api.support.service;

import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.notifications.api.AdminNotifier;
import com.jovx.api.notifications.api.SupportReplyReads;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.support.repository.SupportRepository;
import java.time.Clock;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/** The member's own tickets. */
@Service
@Profile("local-postgres")
public class MemberSupportService extends OwnTicketService {
  private final MemberRecords members;

  public MemberSupportService(SupportRepository repository, ActorAccess actors, MemberRecords members,
      SupportReplyReads replyNotices, AdminNotifier admins,
      @Qualifier("supportTransactions") TransactionTemplate tx, Clock clock) {
    super("MEMBER", "رسالة جديدة من عضو", repository, actors, replyNotices, admins, tx, clock);
    this.members = members;
  }

  @Override
  boolean hold(UUID actor) {
    return members.hold(actor);
  }
}
