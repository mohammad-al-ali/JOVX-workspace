package com.jovx.api.accountdeletion.service;

import com.jovx.api.accountdeletion.dto.AccountDeletionDtos.AdminDeletionView;
import com.jovx.api.accountdeletion.model.AccountDeletionModels;
import com.jovx.api.accountdeletion.model.AccountDeletionModels.*;
import com.jovx.api.accountdeletion.repository.AccountDeletionRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.catalog.api.ProductFavouriteErasure;
import com.jovx.api.membership.api.MembershipErasure;
import com.jovx.api.memberlocation.api.LocationErasure;
import com.jovx.api.notifications.api.NotificationErasure;
import com.jovx.api.partners.api.PartnerFavouriteErasure;
import com.jovx.api.points.api.PointsForfeiture;
import com.jovx.api.rewards.api.RewardsErasure;
import com.jovx.api.sales.api.SalesErasure;
import com.jovx.api.ratings.api.RatingErasure;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AdministrationAccess;
import com.jovx.api.security.api.MemberAccountErasure;
import com.jovx.api.support.api.SupportErasure;
import java.time.Clock;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Manual processing by SUPER_ADMIN or ADMIN with {@code account.deletion.manage}. Completion is one
 * transaction: each owning module erases its own data, or nothing changes at all.
 */
@Service
@Profile("local-postgres")
public class DeletionAdministrationService {
  static final String PERMISSION = "account.deletion.manage";
  static final int MAX_PAGE = 100;

  private final AccountDeletionRepository repository;
  private final AdministrationAccess access;
  private final AccountDirectory directory;
  private final MemberAccountErasure accounts;
  private final MembershipErasure membership;
  private final PointsForfeiture points;
  private final NotificationErasure notifications;
  private final SalesErasure sales;
  private final SupportErasure support;
  private final LocationErasure locations;
  private final RatingErasure ratings;
  private final ProductFavouriteErasure favourites;
  private final PartnerFavouriteErasure partnerFavourites;
  private final RewardsErasure rewards;
  private final TransactionTemplate tx;
  private final Clock clock;

  public DeletionAdministrationService(AccountDeletionRepository repository, AdministrationAccess access,
      AccountDirectory directory, MemberAccountErasure accounts, MembershipErasure membership, PointsForfeiture points,
      NotificationErasure notifications, SalesErasure sales, SupportErasure support, LocationErasure locations,
      RatingErasure ratings, ProductFavouriteErasure favourites, PartnerFavouriteErasure partnerFavourites,
      RewardsErasure rewards,
      @Qualifier("accountDeletionTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.access = access; this.directory = directory; this.accounts = accounts;
    this.membership = membership; this.points = points; this.notifications = notifications; this.sales = sales;
    this.support = support; this.locations = locations; this.ratings = ratings; this.favourites = favourites;
    this.partnerFavourites = partnerFavourites;
    this.rewards = rewards;
    this.tx = tx; this.clock = clock;
  }

  /** Newest first. {@code status} null means all; the page is clamped to 1..{@value #MAX_PAGE}. */
  public List<AdminDeletionView> list(UUID actor, UUID sid, String status, int limit, int offset) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      return views(repository.list(filter(status), Math.max(1, Math.min(limit, MAX_PAGE)), Math.max(0, offset)));
    });
  }

  /** From now on the member cannot cancel. Repeating it changes nothing. */
  public AdminDeletionView startProcessing(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var request = repository.lock(id).orElseThrow(DeletionAdministrationService::notFound);
      if (request.status() == Status.PROCESSING) return view(request);
      if (request.status() != Status.PENDING) throw closed();
      var processing = request.processing(actor, now());
      repository.update(processing);
      return view(processing);
    });
  }

  /** Gives up on a request; the member may then ask again. Repeating it with the same code changes nothing. */
  public AdminDeletionView fail(UUID actor, UUID sid, UUID id, String errorCode) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var request = repository.lock(id).orElseThrow(DeletionAdministrationService::notFound);
      if (request.status() == Status.FAILED && request.errorCode().equals(errorCode)) return view(request);
      if (!request.status().open()) throw closed();
      var failed = request.failed(actor, errorCode, now());
      repository.update(failed);
      return view(failed);
    });
  }

  /**
   * Erases the member. Repeating it on a completed request changes nothing.
   *
   * <p>Lock order: the member's deletion lock (waits for running sales and renewals), the account
   * (sign-in and the member's own commands wait), the request, then the membership and, inside its
   * erasure, the account of each family account the member created.
   */
  public AdminDeletionView complete(UUID actor, UUID sid, UUID id) {
    Completion result = tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var seen = repository.find(id).orElseThrow(DeletionAdministrationService::notFound);
      if (seen.status() == Status.COMPLETED) return new Completion(view(seen), Optional.empty());
      UUID member = seen.member();
      membership.lockForErasure(member);
      boolean erasable = accounts.lockForErasure(member);
      // Read again under its lock: a cancellation or another completion may have got there first.
      var request = repository.lock(id).orElseThrow(DeletionAdministrationService::notFound);
      if (request.status() == Status.COMPLETED) return new Completion(view(request), Optional.empty());
      if (request.status() == Status.PENDING) throw new DomainException(Kind.CONFLICT, "DELETION_REQUEST_NOT_PROCESSING");
      if (request.status() != Status.PROCESSING) throw closed();
      if (!erasable) throw new DomainException(Kind.CONFLICT, "DELETION_TARGET_NOT_MEMBER");
      return erase(request, actor);
    });
    // Only after the commit: a rolled-back completion must keep the picture.
    result.picture().ifPresent(membership::discardPicture);
    return result.view();
  }

  /**
   * Deletes a member at staff's own decision. It takes over the member's open request when there is one and
   * otherwise records one of its own, so every deletion is on the same register.
   */
  public AdminDeletionView deleteMember(UUID actor, UUID sid, UUID member) {
    Completion result = tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      membership.lockForErasure(member);
      if (!accounts.lockForErasure(member) || !membership.memberNumbers(List.of(member)).containsKey(member))
        throw new DomainException(Kind.NOT_FOUND, "MEMBER_NOT_FOUND");
      var request = repository.open(member).flatMap(r -> repository.lock(r.id())).filter(r -> r.status().open())
          .orElseGet(() -> {
            var own = DeletionRequest.pending(UUID.randomUUID(),
                AccountDeletionModels.requestRef(repository.nextRefNumber()), member, Source.ADMIN, now());
            repository.insert(own);
            return own;
          });
      if (request.status() == Status.PENDING) {
        request = request.processing(actor, now());
        repository.update(request);
      }
      return erase(request, actor);
    });
    result.picture().ifPresent(membership::discardPicture);
    return result.view();
  }

  /** Every module erases its own part. The caller holds the member's deletion lock, the account and the request. */
  private Completion erase(DeletionRequest request, UUID actor) {
    UUID member = request.member();
    Instant now = now();
    // Membership first (it locks its row before the account's phone changes), then the identity;
    // notifications only after that, when nothing new can be addressed to the account.
    var picture = membership.erase(member, actor, now);
    accounts.erase(member, now);
    // Before the points: it locks reservations, then products, and the points account always comes last
    // (a reservation locks the product first and then debits the points).
    rewards.eraseMember(member, now);
    points.forfeitAll(member, request.id(), now);
    notifications.eraseAccount(member);
    sales.eraseMember(member, now);
    support.eraseMember(member);
    locations.eraseMember(member);
    // The member's own ratings; those of the family accounts went with them in membership's erasure.
    ratings.eraseAccount(member);
    // Likewise the member's own product favourites.
    favourites.eraseAccount(member);
    // And the member's own partner favourites.
    partnerFavourites.eraseAccount(member);
    var completed = request.completed(actor, now);
    repository.update(completed);
    return new Completion(view(completed), picture);
  }

  private record Completion(AdminDeletionView view, Optional<String> picture) {}

  private AdminDeletionView view(DeletionRequest request) {
    return views(List.of(request)).getFirst();
  }

  /** Member facts are read live and only while the account still has them; nothing is copied into requests. */
  private List<AdminDeletionView> views(List<DeletionRequest> requests) {
    var members = requests.stream().filter(r -> r.status() != Status.COMPLETED).map(DeletionRequest::member)
        .distinct().toList();
    Map<UUID, String> numbers = members.isEmpty() ? Map.of() : membership.memberNumbers(members);
    var people = numbers.isEmpty() ? Map.<UUID, AccountDirectory.AccountSummary>of()
        : directory.summaries(numbers.keySet());
    return requests.stream().map(r -> {
      boolean known = r.status() != Status.COMPLETED && numbers.containsKey(r.member());
      var who = known ? people.get(r.member()) : null;
      return new AdminDeletionView(r.id(), r.requestRef(), r.status(), r.source(), r.requestedAt(), r.updatedAt(),
          r.completedAt(), r.errorCode(), known ? r.member() : null, known ? numbers.get(r.member()) : null,
          who == null ? null : who.name(), who == null ? null : who.phone());
    }).toList();
  }

  private static Status filter(String status) {
    if (status == null || status.isBlank()) return null;
    try {
      return Status.valueOf(status);
    } catch (IllegalArgumentException ex) {
      throw new DomainException(Kind.INVALID, "INVALID_REQUEST");
    }
  }

  private Instant now() {
    return clock.instant().truncatedTo(ChronoUnit.MICROS);
  }

  private static DomainException notFound() {
    return new DomainException(Kind.NOT_FOUND, "DELETION_REQUEST_NOT_FOUND");
  }

  private static DomainException closed() {
    return new DomainException(Kind.CONFLICT, "DELETION_REQUEST_CLOSED");
  }
}
