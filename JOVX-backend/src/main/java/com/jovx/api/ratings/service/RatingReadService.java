package com.jovx.api.ratings.service;

import static com.jovx.api.ratings.service.RatingRules.*;

import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.ratings.dto.RatingDtos.PartnerRatingPage;
import com.jovx.api.ratings.dto.RatingDtos.PublicRatingReason;
import com.jovx.api.ratings.repository.RatingRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.ActorAccess;
import java.util.List;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/** What the public and the signed-in partner read: visible ratings only, and the reasons members may choose. */
@Service
@Profile("local-postgres")
public class RatingReadService {
  /** Delegable to a partner employee by the owner (decision 2026-12-04, confirmed 2026-12-09). */
  static final String VIEW_PERMISSION = "partner.ratings.view";

  private final RatingRepository repository;
  private final PartnerLookup partners;
  private final AccountDirectory directory;
  private final ActorAccess actors;
  private final TransactionTemplate tx;

  public RatingReadService(RatingRepository repository, PartnerLookup partners, AccountDirectory directory,
      ActorAccess actors, @Qualifier("ratingTransactions") TransactionTemplate tx) {
    this.repository = repository; this.partners = partners; this.directory = directory; this.actors = actors;
    this.tx = tx;
  }

  /** Public: an unknown partner and one that is not ACTIVE (not listed publicly) are both PARTNER_NOT_FOUND. */
  public PartnerRatingPage publicRatings(UUID partnerId, Integer offset, Integer limit) {
    var page = page(offset, limit);
    if (partners.byId(partnerId).filter(p -> p.active()).isEmpty()) throw partnerNotFound();
    return tx.execute(s -> view(partnerId, repository.summary(partnerId),
        repository.visible(partnerId, page.limit(), page.offset()), page, directory));
  }

  /** Active reasons in display order. */
  public List<PublicRatingReason> reasons() {
    return repository.reasons(true).stream().map(r -> new PublicRatingReason(r.id(), r.label())).toList();
  }

  /**
   * The ratings of the signed-in partner's own partner: the PARTNER owner always, a PARTNER_EMPLOYEE holding
   * {@code partner.ratings.view} for the partner it works for (read-only, the same view). Whatever the partner's status.
   */
  public PartnerRatingPage partnerRatings(UUID actor, UUID sid, String role, Integer offset, Integer limit) {
    var page = page(offset, limit);
    return tx.execute(s -> {
      UUID partnerId;
      if ("PARTNER".equals(role)) {
        actors.requireRole(actor, sid, "PARTNER");
        partnerId = partners.ownedBy(actor).orElseThrow(RatingRules::partnerNotFound).id();
      } else {
        actors.requireRole(actor, sid, "PARTNER_EMPLOYEE");
        actors.requirePermission(actor, sid, VIEW_PERMISSION);
        partnerId = partners.employerOf(actor).orElseThrow(() -> error(Kind.FORBIDDEN, "FORBIDDEN")).id();
      }
      return view(partnerId, repository.summary(partnerId), repository.visible(partnerId, page.limit(),
          page.offset()), page, directory);
    });
  }
}
