package com.jovx.api.membership.service;

import com.jovx.api.membership.dto.RenewalContactDtos.*;
import com.jovx.api.membership.repository.RenewalContactRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.PhoneNumbers;
import java.time.Clock;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The staff WhatsApp number for membership renewal (owner decision 2026-12-13). Only SUPER_ADMIN sets it; the
 * card holder reads it to open WhatsApp after sending a renewal request. Family accounts do not renew.
 * The same number is public for "how do I get a card" (owner decision 2026-12-19): a visitor has no session.
 */
@Service
@Profile("local-postgres")
public class RenewalContactService {
  private final RenewalContactRepository repository;
  private final ActorAccess actors;
  private final TransactionTemplate tx;
  private final Clock clock;

  public RenewalContactService(
      RenewalContactRepository repository, ActorAccess actors,
      @Qualifier("membershipTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.actors = actors; this.tx = tx; this.clock = clock;
  }

  public RenewalContactView forAdmin(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "SUPER_ADMIN");
      return view();
    });
  }

  /** Idempotent: the same number again only refreshes who set it and when. */
  public RenewalContactView update(UUID actor, UUID sid, RenewalContactRequest r) {
    String phone = normalized(r.whatsappPhone());
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "SUPER_ADMIN");
      repository.saveWhatsappPhone(phone, actor, clock.instant());
      return new RenewalContactView(phone);
    });
  }

  public RenewalContactView forMember(UUID actor, UUID sid) {
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      return view();
    });
  }

  /** No session: the number is the staff's public contact for getting a card. */
  public RenewalContactView forPublic() {
    return tx.execute(s -> view());
  }

  /** Null or blank clears; anything else must be a valid number with a country code, or a Syrian number without one (400 INVALID_PHONE_NUMBER). */
  static String normalized(String typed) {
    return typed == null || typed.isBlank() ? null : PhoneNumbers.normalize(typed);
  }

  private RenewalContactView view() {
    return new RenewalContactView(repository.whatsappPhone().orElse(null));
  }
}
