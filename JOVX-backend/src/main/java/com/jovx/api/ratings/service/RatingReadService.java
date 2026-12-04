package com.jovx.api.ratings.service;

import static com.jovx.api.ratings.service.RatingRules.*;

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

  /** The signed-in PARTNER owner's ratings, whatever the partner's status; the same view as the public one. */
  public PartnerRatingPage partnerRatings(UUID actor, UUID sid, Integer offset, Integer limit) {
    var page = page(offset, limit);
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "PARTNER");
      UUID partnerId = partners.ownedBy(actor).orElseThrow(RatingRules::partnerNotFound).id();
      return view(partnerId, repository.summary(partnerId), repository.visible(partnerId, page.limit(),
          page.offset()), page, directory);
    });
  }
}
