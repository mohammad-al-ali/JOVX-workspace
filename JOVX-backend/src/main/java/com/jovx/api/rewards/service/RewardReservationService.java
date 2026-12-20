package com.jovx.api.rewards.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.membership.api.MemberRecords;
import com.jovx.api.membership.api.MemberStanding;
import com.jovx.api.points.api.PointsDebits;
import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.model.RewardRules;
import com.jovx.api.rewards.repository.RewardsRepository;
import com.jovx.api.security.api.ActorAccess;
import java.time.Clock;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The card holder's side of the points store: reserve one piece of a product, and read the own reservations.
 *
 * <p>A reservation is ONE transaction: the product row is locked, one piece is taken, the reservation is stored and the
 * points are debited, all together or not at all. Lock order (the module's, written in {@code RewardsRepository}): the
 * member's advisory lock, the member's account row (the session re-check), the request, the product, the points
 * account. Only the card holder (MEMBER) reserves; a family account is refused with its own error.
 */
@Service
@Profile("local-postgres")
public class RewardReservationService {
  static final String POINTS_KIND = "REWARD_RESERVED";
  static final int MAX_OFFSET = 10_000, MAX_LIMIT = 100, DEFAULT_LIMIT = 20;
  private final RewardsRepository repository;
  private final ActorAccess actors;
  private final MemberStanding standing;
  private final MemberRecords members;
  private final PointsDebits points;
  private final RewardViews views;
  private final RewardEvents events;
  private final TransactionTemplate tx;
  private final Clock clock;

  public RewardReservationService(RewardsRepository repository, ActorAccess actors, MemberStanding standing,
      MemberRecords members, PointsDebits points, RewardViews views, RewardEvents events,
      @Qualifier("rewardsTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository;
    this.actors = actors;
    this.standing = standing;
    this.members = members;
    this.points = points;
    this.views = views;
    this.events = events;
    this.tx = tx;
    this.clock = clock;
  }

  /**
   * Reserves one piece for the card holder. A retry with the same requestId returns the reservation it made; the
   * same requestId for another product or another member is REQUEST_ID_REUSED.
   *
   * @param role the signed-in account's role claim: FAMILY_MEMBER is refused before anything else
   */
  public RewardReservationView reserve(UUID actor, UUID sid, String role, ReserveRequest request) {
    if ("FAMILY_MEMBER".equals(role)) throw fail(Kind.FORBIDDEN, "REWARD_FAMILY_NOT_ALLOWED");
    return tx.execute(s -> {
      // Held before the account row that the session check locks: a deletion of the member takes them in that order.
      boolean member = members.hold(actor);
      actors.requireRole(actor, sid, "MEMBER");
      if (!member) throw fail(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
      repository.lockRequest(request.requestId());
      var earlier = repository.reservationByRequest(request.requestId());
      if (earlier.isPresent()) {
        var r = earlier.get();
        if (!r.memberAccount().equals(actor) || !r.productId().equals(request.productId()))
          throw fail(Kind.CONFLICT, "REQUEST_ID_REUSED");
        return views.member(r);
      }
      var now = clock.instant();
      if (!standing.termActive(actor)) throw fail(Kind.CONFLICT, "MEMBERSHIP_EXPIRED");
      if (!standing.canTransact(actor)) throw fail(Kind.CONFLICT, "CARD_NOT_ACTIVE");
      var product = repository.lockProduct(request.productId())
          .filter(p -> p.visibility() == Visibility.PUBLISHED)
          .orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND"));
      if (product.stock() < 1) throw fail(Kind.CONFLICT, "REWARD_OUT_OF_STOCK");
      var lastDay = RewardRules.lastDay(now, product.pickupMonths());
      var reservation = new Reservation(UUID.randomUUID(), request.requestId(), actor, product.id(), product.name(),
          product.pointsPrice(), product.pickupPlace(), lastDay, RewardRules.expiresAt(lastDay), Status.READY, now,
          null, null, null, null, null, null, null, null, null);
      repository.insertReservation(reservation);
      repository.takePiece(product.id(), now);
      // Last, so a refusal rolls the stored reservation and the taken piece back with everything else.
      if (!points.debit(actor, product.pointsPrice(), POINTS_KIND, reservation.id(), now))
        throw fail(Kind.CONFLICT, "INSUFFICIENT_POINTS");
      events.reserved(reservation, now);
      return views.member(reservation);
    });
  }

  /** The signed-in card holder's own reservations, newest first; status is an optional filter. */
  public RewardReservationPage mine(UUID actor, UUID sid, String statusText, Integer offset, Integer limit) {
    Status status = statusText == null || statusText.isBlank() ? null
        : Status.parse(statusText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_REWARD_STATUS"));
    int from = offset == null ? 0 : offset, size = limit == null ? DEFAULT_LIMIT : limit;
    if (from < 0 || from > MAX_OFFSET || size < 1 || size > MAX_LIMIT) throw fail(Kind.INVALID, "INVALID_QUERY");
    return tx.execute(s -> {
      actors.requireRole(actor, sid, "MEMBER");
      var page = repository.memberPage(actor, status, from, size);
      return new RewardReservationPage(views.member(page.items()), page.total(), from, size);
    });
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
