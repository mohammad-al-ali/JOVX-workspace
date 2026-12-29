package com.jovx.api.rewards.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.common.storage.UploadsInProgress;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.points.api.PointsCredits;
import com.jovx.api.rewards.dto.RewardDtos.*;
import com.jovx.api.rewards.model.RewardModels.*;
import com.jovx.api.rewards.model.RewardRules;
import com.jovx.api.rewards.repository.RewardsRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.LocalDate;
import java.util.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Administration of the points store (owner decisions 2026-12-18). SUPER_ADMIN, or ADMIN holding
 * {@code rewards.manage}; the permission is checked again inside every transaction. Products, their stock, picture and
 * visibility, the reservations list and the cancellation of a READY reservation. Every change is audited in
 * {@code reward_admin_events}. Storage is never called inside a transaction; a replaced image is recorded for removal
 * in the transaction that stops using it.
 *
 * <p>Lock order: reservation, product, then the member's points account (as in every flow of this module).
 */
@Service
@Profile("local-postgres")
public class RewardAdministrationService {
  static final String PERMISSION = "rewards.manage";
  static final int MAX_OFFSET = 10_000, MAX_LIMIT = 100, DEFAULT_LIMIT = 20;
  /** The most accounts one member search may match; a wider search is narrowed by the administrator. */
  static final int MAX_SEARCH_MATCHES = 50;
  static final String POINTS_KIND = "REWARD_CANCELLED";
  private static final Logger LOG = LoggerFactory.getLogger(RewardAdministrationService.class);
  private final RewardsRepository repository;
  private final AdministrationAccess admin;
  private final AccountDirectory accounts;
  private final PointsCredits points;
  private final RewardMemberLocks locks;
  private final RewardViews views;
  private final RewardEvents events;
  private final ImageStore images;
  private final ImageProcessor processor;
  private final ObjectDeletions deletions;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final UploadsInProgress uploads = new UploadsInProgress();

  public RewardAdministrationService(RewardsRepository repository, AdministrationAccess admin,
      AccountDirectory accounts, PointsCredits points, RewardMemberLocks locks, RewardViews views, RewardEvents events,
      ImageStore images,
      ImageProcessor processor, ObjectDeletions deletions, @Qualifier("rewardsTransactions") TransactionTemplate tx,
      Clock clock) {
    this.repository = repository;
    this.admin = admin;
    this.accounts = accounts;
    this.points = points;
    this.locks = locks;
    this.views = views;
    this.events = events;
    this.images = images;
    this.processor = processor;
    this.deletions = deletions;
    this.tx = tx;
    this.clock = clock;
  }

  // ---- products ----

  /** A retry with the same requestId returns the product it already created, whatever the body. */
  public AdminRewardProductView create(UUID actor, UUID sid, CreateRewardProductRequest r) {
    var visibility = Visibility.parse(r.visibility()).orElseThrow(() -> fail(Kind.INVALID, "INVALID_REWARD_VISIBILITY"));
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.lockRequest(r.requestId());
      var existing = repository.productByRequest(r.requestId());
      if (existing.isPresent()) return views.adminProduct(existing.get());
      var now = clock.instant();
      var d = draft(r.name(), r.description(), r.pointsPrice(), r.stock(), r.pickupPlace(),
          r.pickupMonths() == null ? RewardRules.DEFAULT_MONTHS : r.pickupMonths());
      var p = new Product(UUID.randomUUID(), r.requestId(), d.name(), d.description(), null, d.pointsPrice(), d.stock(),
          d.pickupPlace(), d.pickupMonths(), visibility, actor, now, now);
      repository.insertProduct(p);
      repository.audit(p.id(), null, actor, "PRODUCT_CREATED", null, now);
      return views.adminProduct(p);
    });
  }

  /**
   * Replaces the editable fields. The stock is the final available quantity: editing it is audited with the old and
   * the new value. It must come with the stock the administrator saw ({@code expectedStock}); under the product lock, a
   * different current stock means reservations came in meanwhile, and the call is refused with 409
   * REWARD_STOCK_CHANGED and changes nothing. Existing reservations keep what they froze.
   */
  public AdminRewardProductView update(UUID actor, UUID sid, UUID id, UpdateRewardProductRequest r) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = repository.lockProduct(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND"));
      var now = clock.instant();
      var d = draft(r.name(), r.description(), r.pointsPrice(), r.stock(), r.pickupPlace(), r.pickupMonths());
      if (r.expectedStock() == null || r.expectedStock() != current.stock()) throw fail(Kind.CONFLICT, "REWARD_STOCK_CHANGED");
      repository.updateProduct(id, d, now);
      repository.audit(id, null, actor, "PRODUCT_UPDATED", null, now);
      if (current.stock() != d.stock())
        repository.audit(id, null, actor, "STOCK_CHANGED", current.stock() + ">" + d.stock(), now);
      return views.adminProduct(repository.product(id).orElseThrow());
    });
  }

  /** Asking for the current visibility changes and records nothing. */
  public AdminRewardProductView setVisibility(UUID actor, UUID sid, UUID id, String visibilityText) {
    var visibility = Visibility.parse(visibilityText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_REWARD_VISIBILITY"));
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = repository.lockProduct(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND"));
      if (current.visibility() == visibility) return views.adminProduct(current);
      var now = clock.instant();
      repository.setVisibility(id, visibility, now);
      repository.audit(id, null, actor, visibility == Visibility.PUBLISHED ? "PRODUCT_SHOWN" : "PRODUCT_HIDDEN", null,
          now);
      return views.adminProduct(repository.product(id).orElseThrow());
    });
  }

  public AdminRewardProductView product(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      return views.adminProduct(repository.product(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND")));
    });
  }

  /** Newest first, hidden products included; visibility and a part of the name are optional filters. */
  public AdminRewardProductPage products(UUID actor, UUID sid, String visibilityText, String search, Integer offset,
      Integer limit) {
    Visibility visibility = blank(visibilityText) ? null
        : Visibility.parse(visibilityText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_REWARD_VISIBILITY"));
    int from = offset == null ? 0 : offset, size = limit == null ? DEFAULT_LIMIT : limit;
    if (from < 0 || from > MAX_OFFSET || size < 1 || size > MAX_LIMIT) throw fail(Kind.INVALID, "INVALID_QUERY");
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var page = repository.productPage(visibility, search, from, size);
      return new AdminRewardProductPage(page.items().stream().map(views::adminProduct).toList(), page.total(), from, size);
    });
  }

  // ---- image ----

  /**
   * Stores the image (JPEG or PNG up to 2 MB, re-encoded as JPEG) and makes it the product's, replacing any earlier
   * one. One upload at a time per administrator.
   */
  public AdminRewardProductView uploadImage(UUID actor, UUID sid, UUID id, byte[] upload) {
    if (!images.configured()) throw fail(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED");
    if (!uploads.tryStart(actor)) throw fail(Kind.CONFLICT, "IMAGE_UPLOAD_IN_PROGRESS");
    try {
      return replaceImage(actor, sid, id, upload);
    } finally {
      uploads.finish(actor);
    }
  }

  private AdminRewardProductView replaceImage(UUID actor, UUID sid, UUID id, byte[] upload) {
    // Refuse before spending CPU or storage; checked again under the row lock when recording.
    tx.executeWithoutResult(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.product(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND"));
    });
    ImageProcessor.Processed processed;
    try {
      processed = processor.process(upload);
    } catch (ImageProcessor.Rejected e) {
      throw switch (e.failure()) {
        case TOO_LARGE -> fail(Kind.INVALID, "IMAGE_TOO_LARGE");
        case UNSUPPORTED -> fail(Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED");
        case UNREADABLE -> fail(Kind.INVALID, "IMAGE_UNREADABLE");
        case BUSY -> fail(Kind.UNAVAILABLE, "IMAGE_PROCESSING_BUSY");
      };
    }
    String key = "rewards/" + id + "/" + UUID.randomUUID() + ".jpg";
    try {
      images.put(key, processed.bytes(), processed.contentType());
    } catch (RuntimeException e) {
      LOG.warn("Reward image upload to image storage failed", e);
      deletions.deleteNow(key); // a timed-out upload may still have created the object
      throw fail(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");
    }
    record Replaced(AdminRewardProductView view, String previous) {}
    Replaced result;
    try {
      result = tx.execute(s -> {
        admin.require(actor, sid, PERMISSION);
        var current = repository.lockProduct(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_PRODUCT_NOT_FOUND"));
        var now = clock.instant();
        repository.setImage(id, key, now);
        repository.audit(id, null, actor, "PRODUCT_IMAGE_CHANGED", null, now);
        if (current.imageKey() != null) deletions.schedule(current.imageKey(), now);
        return new Replaced(views.adminProduct(repository.product(id).orElseThrow()), current.imageKey());
      });
    } catch (DomainException e) {
      // Refused by a rule: nothing was written, so the new object is unused.
      deletions.deleteNow(key);
      throw e;
    }
    // Any other failure keeps the object: a failed commit does not prove the row was not written.
    if (result.previous() != null) deletions.deleteNow(result.previous());
    return result.view();
  }

  // ---- reservations ----

  /**
   * Newest first. Filters (all optional): status; productId; memberId (an account id); search (part of a member's name
   * or phone, matched through the account directory, at most {@value #MAX_SEARCH_MATCHES} accounts); deadlineFrom and
   * deadlineTo (YYYY-MM-DD Damascus days, both included, compared with each reservation's last day).
   */
  public AdminReservationPage reservations(UUID actor, UUID sid, String statusText, UUID productId, UUID memberId,
      String search, String deadlineFromText, String deadlineToText, Integer offset, Integer limit) {
    Status status = blank(statusText) ? null
        : Status.parse(statusText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_REWARD_STATUS"));
    LocalDate from = blank(deadlineFromText) ? null : date(deadlineFromText);
    LocalDate to = blank(deadlineToText) ? null : date(deadlineToText);
    if (from != null && to != null && from.isAfter(to)) throw fail(Kind.INVALID, "INVALID_DATE_RANGE");
    int start = offset == null ? 0 : offset, size = limit == null ? DEFAULT_LIMIT : limit;
    if (start < 0 || start > MAX_OFFSET || size < 1 || size > MAX_LIMIT) throw fail(Kind.INVALID, "INVALID_QUERY");
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      Set<UUID> members = null;
      if (!blank(search)) members = new HashSet<>(accounts.search("MEMBER", search, MAX_SEARCH_MATCHES));
      if (memberId != null) {
        if (members == null) members = Set.of(memberId);
        else members.retainAll(Set.of(memberId));
      }
      var page = repository.adminPage(new ReservationFilter(status, productId, members, from, to), start, size);
      return new AdminReservationPage(views.admin(page.items()), page.total(), start, size);
    });
  }

  public AdminReservationView reservation(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      return views.admin(repository.reservation(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND")));
    });
  }

  /**
   * Cancels a READY reservation: the points go back to the member, the piece goes back to the stock, the change is
   * audited and the member is told. The reason is mandatory. Repeating the call on a cancelled reservation changes
   * nothing and answers it. A delivered or expired reservation, or one past its deadline (it is expired, and expiry
   * returns no points), is a 409. Lock order: the member's locks, the reservation, the product, the points account
   * (see {@code RewardsRepository}); the state is read again under the reservation lock.
   */
  public AdminReservationView cancel(UUID actor, UUID sid, UUID id, String reasonText) {
    String reason = RewardRules.normalized(reasonText);
    if (!RewardRules.validText(reason, RewardRules.MAX_REASON)) throw fail(Kind.INVALID, "INVALID_CANCEL_REASON");
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      // Read without a lock only to learn the member; the member's locks come before any reservation or product row.
      var seen = repository.reservation(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND"));
      boolean member = locks.hold(seen.memberAccount());
      var current = repository.lockReservation(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND"));
      var now = clock.instant();
      switch (current.status()) {
        case CANCELLED -> { return views.admin(current); }
        case DELIVERED -> throw fail(Kind.CONFLICT, "REWARD_ALREADY_DELIVERED");
        case EXPIRED -> throw fail(Kind.CONFLICT, "REWARD_EXPIRED");
        case READY -> { }
      }
      if (current.pastDeadline(now)) throw fail(Kind.CONFLICT, "REWARD_DEADLINE_PASSED");
      if (!member) throw fail(Kind.NOT_FOUND, "REWARD_RESERVATION_NOT_FOUND");
      repository.lockProduct(current.productId());
      repository.returnPiece(current.productId(), now);
      repository.markCancelled(id, now, actor, reason);
      points.credit(current.memberAccount(), current.pointsPaid(), POINTS_KIND, id, now);
      repository.audit(current.productId(), id, actor, "RESERVATION_CANCELLED", null, now);
      var cancelled = repository.reservation(id).orElseThrow();
      events.cancelled(cancelled, now);
      return views.admin(cancelled);
    });
  }

  // ---- rules ----

  ProductDraft draft(String nameText, String descriptionText, Long price, Integer stock, String placeText, int months) {
    String name = RewardRules.normalized(nameText);
    if (!RewardRules.validLine(name, RewardRules.MAX_NAME)) throw fail(Kind.INVALID, "INVALID_REWARD_NAME");
    String description = RewardRules.normalized(descriptionText);
    if (description != null && description.isEmpty()) description = null;
    if (description != null && !RewardRules.validText(description, RewardRules.MAX_DESCRIPTION))
      throw fail(Kind.INVALID, "INVALID_REWARD_DESCRIPTION");
    if (price == null || !RewardRules.validPrice(price)) throw fail(Kind.INVALID, "INVALID_REWARD_PRICE");
    if (stock == null || !RewardRules.validStock(stock)) throw fail(Kind.INVALID, "INVALID_REWARD_STOCK");
    String place = RewardRules.normalized(placeText);
    if (!RewardRules.validLine(place, RewardRules.MAX_PLACE)) throw fail(Kind.INVALID, "INVALID_PICKUP_PLACE");
    if (!RewardRules.validMonths(months)) throw fail(Kind.INVALID, "INVALID_PICKUP_MONTHS");
    return new ProductDraft(name, description, price, stock, place, months);
  }

  private static LocalDate date(String text) {
    try {
      return LocalDate.parse(text.strip());
    } catch (java.time.format.DateTimeParseException e) {
      throw fail(Kind.INVALID, "INVALID_DATE_RANGE");
    }
  }

  private static boolean blank(String text) {
    return text == null || text.isBlank();
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
