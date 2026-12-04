package com.jovx.api.ratings.service;

import static com.jovx.api.ratings.service.RatingRules.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.notifications.api.Notifier;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.ratings.dto.RatingDtos.MemberRatingView;
import com.jovx.api.ratings.dto.RatingDtos.RateRequest;
import com.jovx.api.ratings.model.RatingModels;
import com.jovx.api.ratings.model.RatingModels.*;
import com.jovx.api.ratings.repository.RatingRepository;
import com.jovx.api.security.api.ActionLimits;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * A MEMBER or FAMILY_MEMBER account's own rating of a partner: one per account and partner, changed by giving it
 * again (PUT), never deleted by the member.
 *
 * <p>Lock order of a write: the account (the session re-check), the rating, the chosen reason (shared), the
 * account's rate-limit window. A first insert does not rely on the account lock: it is ON CONFLICT DO NOTHING and
 * re-reads the stored rating when another delivery got there first. An account
 * deletion or a family account closure takes the account first, so it waits for a running write and a later write
 * finds the session gone.
 */
@Service
@Profile("local-postgres")
public class MemberRatingService {
  static final Set<String> RATERS = Set.of("MEMBER", "FAMILY_MEMBER");
  /** The notification names no rater: the partner reads names in its ratings list. */
  static final String NEW_TITLE = "تقييم جديد";
  static final String CHANGED_TITLE = "تعديل تقييم";
  /** Against a flood of notifications from flipping stars: real writes per account, all partners together. */
  static final int MAX_CHANGES = 20;
  static final java.time.Duration CHANGE_WINDOW = java.time.Duration.ofHours(1);
  static final String LIMIT_KEY = "partner-rating:";

  private final RatingRepository repository;
  private final ActorAccess actors;
  private final PartnerLookup partners;
  private final Notifier notifier;
  private final ActionLimits limits;
  private final TransactionTemplate tx;
  private final Clock clock;

  public MemberRatingService(RatingRepository repository, ActorAccess actors, PartnerLookup partners,
      Notifier notifier, ActionLimits limits, @Qualifier("ratingTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.actors = actors; this.partners = partners; this.notifier = notifier;
    this.limits = limits; this.tx = tx; this.clock = clock;
  }

  /**
   * The account's own rating, whatever the partner's status. Without one: RATING_NOT_FOUND for an active partner,
   * PARTNER_NOT_FOUND for one that is unknown or not active (as on the public route).
   */
  public MemberRatingView mine(UUID actor, UUID sid, String role, UUID partnerId) {
    return tx.execute(s -> {
      requireRater(actor, sid, role);
      var partner = partners.byId(partnerId).orElseThrow(RatingRules::partnerNotFound);
      var own = repository.own(partnerId, actor);
      if (own.isEmpty() && !partner.active()) throw partnerNotFound();
      return own.map(MemberRatingService::view).orElseThrow(RatingRules::ratingNotFound);
    });
  }

  /**
   * Creates or replaces the account's rating. Sending what is already stored writes nothing, notifies nobody and
   * uses no allowance, so a retry is harmless. Every real write (first rating or change) takes one of
   * {@value #MAX_CHANGES} places per account and hour, else RATE_LIMITED; a refused call changes nothing. The
   * partner's owner is notified of a new rating and of changed stars. A partner that is not active is
   * PARTNER_NOT_ACTIVE for an account that already rated it, PARTNER_NOT_FOUND otherwise.
   */
  public MemberRatingView rate(UUID actor, UUID sid, String role, UUID partnerId, RateRequest request) {
    Integer stars = request.stars();
    if (!RatingModels.validStars(stars)) throw error(Kind.INVALID, "INVALID_STARS");
    if (request.reasonId() == null && RatingModels.reasonRequired(stars)) throw error(Kind.INVALID, "REASON_REQUIRED");
    return tx.execute(s -> {
      requireRater(actor, sid, role);
      var partner = partners.byId(partnerId).orElseThrow(RatingRules::partnerNotFound);
      var before = repository.lockOwn(partnerId, actor);
      if (RatingModels.ONLY_ACTIVE_PARTNERS && !partner.active())
        throw before.isPresent() ? error(Kind.CONFLICT, "PARTNER_NOT_ACTIVE") : partnerNotFound();
      String label = request.reasonId() == null ? null : repository.reasonForShare(request.reasonId())
          .filter(Reason::active).orElseThrow(() -> error(Kind.INVALID, "UNKNOWN_REASON")).label();
      Instant now = now(clock);
      var change = Change.of(before, stars, request.reasonId());
      Rating saved;
      if (change == Change.NOTHING) {
        saved = before.orElseThrow();
      } else {
        // Joins this transaction: a rollback, or a refusal below, gives the place back.
        long wait = limits.reserve(LIMIT_KEY + actor, MAX_CHANGES, CHANGE_WINDOW);
        if (wait > 0) throw DomainException.rateLimited("RATE_LIMITED", wait);
        if (change == Change.NEW) {
          var given = Rating.given(partnerId, actor, stars, request.reasonId(), now);
          if (repository.insert(given)) {
            saved = given;
          } else {
            // Another delivery of the first rating committed meanwhile: this one is a change of it, or nothing.
            before = repository.lockOwn(partnerId, actor);
            change = Change.of(before, stars, request.reasonId());
            saved = change == Change.NOTHING ? before.orElseThrow() : edit(before.orElseThrow(), stars, request, now);
          }
        } else {
          saved = edit(before.orElseThrow(), stars, request, now);
        }
      }
      if (change.notifiesPartner(saved.visible())) notifyOwner(saved, change, now);
      return view(new Listed(saved, label));
    });
  }

  private Rating edit(Rating stored, int stars, RateRequest request, Instant now) {
    var edited = stored.edited(stars, request.reasonId(), now);
    repository.update(edited);
    return edited;
  }

  private void notifyOwner(Rating rating, Change change, Instant now) {
    partners.ownerAccount(rating.partnerId()).ifPresent(owner -> notifier.notify(owner, Notifier.PARTNER_RATED,
        change == Change.NEW ? NEW_TITLE : CHANGED_TITLE, body(rating.stars(), change),
        Map.of("partnerId", rating.partnerId().toString(), "ratingId", rating.id().toString(),
            "stars", Integer.toString(rating.stars())), now));
  }

  static String body(int stars, Change change) {
    return change == Change.NEW
        ? "قيّم أحد الأعضاء متجرك بـ " + stars + " من 5 نجوم."
        : "عدّل أحد الأعضاء تقييمه لمتجرك إلى " + stars + " من 5 نجوم.";
  }

  /** The role comes from the token and is re-checked against the stored account, whose row stays locked. */
  private void requireRater(UUID actor, UUID sid, String role) {
    if (role == null || !RATERS.contains(role)) throw error(Kind.FORBIDDEN, "FORBIDDEN");
    actors.requireRole(actor, sid, role);
  }

  private static MemberRatingView view(Listed listed) {
    var r = listed.rating();
    return new MemberRatingView(r.partnerId(), r.stars(), r.reasonId(), listed.reasonLabel(), !r.visible(),
        r.createdAt(), r.updatedAt());
  }
}
