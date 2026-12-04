package com.jovx.api.ratings.service;

import static com.jovx.api.ratings.service.RatingRules.*;

import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.ratings.dto.RatingDtos.*;
import com.jovx.api.ratings.model.RatingModels.*;
import com.jovx.api.ratings.repository.RatingRepository;
import com.jovx.api.security.api.AccountDirectory;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Moderation of ratings and the list of reasons: SUPER_ADMIN, or ADMIN with {@code partner.rating.manage}. Hiding and
 * restoring are recorded in {@code partner_rating_moderations} (who, when, why).
 */
@Service
@Profile("local-postgres")
public class RatingAdministrationService {
  static final String PERMISSION = "partner.rating.manage";

  private final RatingRepository repository;
  private final AdministrationAccess access;
  private final PartnerLookup partners;
  private final AccountDirectory directory;
  private final TransactionTemplate tx;
  private final Clock clock;

  public RatingAdministrationService(RatingRepository repository, AdministrationAccess access, PartnerLookup partners,
      AccountDirectory directory, @Qualifier("ratingTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository; this.access = access; this.partners = partners; this.directory = directory;
    this.tx = tx; this.clock = clock;
  }

  /** Newest change first; status VISIBLE or HIDDEN, blank for both (otherwise INVALID_QUERY). */
  public AdminRatingPage list(UUID actor, UUID sid, UUID partnerId, String status, Integer offset, Integer limit) {
    var page = page(offset, limit);
    Status filter = status(status);
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var rows = repository.all(partnerId, filter, page.limit(), page.offset());
      return new AdminRatingPage(repository.countAll(partnerId, filter), page.offset(), page.limit(), views(rows));
    });
  }

  /** Hiding a hidden rating returns it unchanged and keeps the first reason. */
  public AdminRatingView hide(UUID actor, UUID sid, UUID id, HideRatingRequest request) {
    String reason = Texts.hideReason(request.reason()).orElseThrow(() -> error(Kind.INVALID, "INVALID_REQUEST"));
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var rating = repository.lock(id).orElseThrow(RatingRules::ratingNotFound);
      if (!rating.visible()) return view(rating);
      Instant now = now(clock);
      var hidden = rating.hide(reason, actor, now);
      repository.update(hidden);
      repository.moderation(id, "HIDE", reason, actor, now);
      return view(hidden);
    });
  }

  /** Restoring a visible rating returns it unchanged. */
  public AdminRatingView restore(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      var rating = repository.lock(id).orElseThrow(RatingRules::ratingNotFound);
      if (rating.visible()) return view(rating);
      var restored = rating.restore();
      repository.update(restored);
      repository.moderation(id, "RESTORE", null, actor, now(clock));
      return view(restored);
    });
  }

  /** Every reason, switched off ones included, in display order. */
  public List<RatingReasonView> reasons(UUID actor, UUID sid) {
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      return repository.reasons(false).stream().map(RatingAdministrationService::view).toList();
    });
  }

  /**
   * A label that already exists returns that reason unchanged (also when it is switched off: PUT switches it on), so
   * a retried creation adds nothing.
   */
  public RatingReasonView createReason(UUID actor, UUID sid, CreateRatingReasonRequest request) {
    String label = label(request.label());
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      repository.lockReasons();
      var existing = repository.reasonByLabel(label);
      if (existing.isPresent()) return view(existing.get());
      int order = request.sortOrder() == null ? repository.nextSortOrder() : request.sortOrder();
      return view(repository.insertReason(label, order, now(clock)));
    });
  }

  /** Stores label, active and sortOrder as sent. A label used by another reason is REASON_LABEL_TAKEN. */
  public RatingReasonView updateReason(UUID actor, UUID sid, UUID id, UpdateRatingReasonRequest request) {
    String label = label(request.label());
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      repository.lockReasons();
      var reason = repository.lockReason(id).orElseThrow(() -> error(Kind.NOT_FOUND, "REASON_NOT_FOUND"));
      if (repository.reasonByLabel(label).filter(other -> !other.id().equals(id)).isPresent())
        throw error(Kind.CONFLICT, "REASON_LABEL_TAKEN");
      var updated = new Reason(id, label, request.active(), request.sortOrder(), reason.createdAt(),
          reason.label().equals(label) && reason.active() == request.active()
              && reason.sortOrder() == request.sortOrder() ? reason.updatedAt() : now(clock));
      if (!updated.equals(reason)) repository.updateReason(updated);
      return view(updated);
    });
  }

  /**
   * One atomic reorder: the ids must be every reason exactly once; each gets 10, 20, 30... in the order sent.
   * Sending the current order changes nothing.
   */
  public List<RatingReasonView> reorderReasons(UUID actor, UUID sid, ReorderRatingReasonsRequest request) {
    var ids = request.ids();
    return tx.execute(s -> {
      access.require(actor, sid, PERMISSION);
      repository.lockReasons();
      var all = repository.reasons(false);
      var byId = new HashMap<UUID, Reason>();
      all.forEach(r -> byId.put(r.id(), r));
      if (ids.size() != all.size() || !byId.keySet().equals(new HashSet<>(ids)))
        throw error(Kind.INVALID, "INVALID_REQUEST");
      Instant now = now(clock);
      var result = new ArrayList<RatingReasonView>();
      for (int i = 0; i < ids.size(); i++) {
        var reason = byId.get(ids.get(i));
        int order = Math.min((i + 1) * 10, com.jovx.api.ratings.model.RatingModels.MAX_SORT_ORDER);
        var placed = reason.sortOrder() == order ? reason
            : new Reason(reason.id(), reason.label(), reason.active(), order, reason.createdAt(), now);
        if (placed != reason) repository.updateReason(placed);
        result.add(view(placed));
      }
      return result;
    });
  }

  private static String label(String value) {
    return Texts.label(value).orElseThrow(() -> error(Kind.INVALID, "INVALID_REQUEST"));
  }

  private static Status status(String value) {
    if (value == null || value.isBlank()) return null;
    try {
      return Status.valueOf(value);
    } catch (IllegalArgumentException ex) {
      throw error(Kind.INVALID, "INVALID_QUERY");
    }
  }

  private AdminRatingView view(Rating rating) {
    var label = rating.reasonId() == null ? null : repository.reasonLabel(rating.reasonId()).orElse(null);
    return views(List.of(new Listed(rating, label))).getFirst();
  }

  /** Partner and member names are read live, once per page. */
  private List<AdminRatingView> views(List<Listed> rows) {
    var partnerNames = new HashMap<UUID, String>();
    var refs = rows.isEmpty() ? Map.<UUID, com.jovx.api.partners.api.PartnerLookup.PartnerRef>of()
        : partners.byIds(rows.stream().map(r -> r.rating().partnerId()).distinct().toList());
    refs.forEach((id, ref) -> partnerNames.put(id, ref.name()));
    var names = names(rows.stream().map(r -> r.rating().account()).distinct().toList(), directory);
    return rows.stream().map(listed -> {
      var r = listed.rating();
      return new AdminRatingView(r.id(), r.partnerId(), partnerNames.get(r.partnerId()), r.account(),
          names.get(r.account()), r.stars(), r.reasonId(), listed.reasonLabel(), r.status(), r.hiddenReason(),
          r.hiddenBy(), r.hiddenAt(), r.createdAt(), r.updatedAt());
    }).toList();
  }

  private static RatingReasonView view(Reason r) {
    return new RatingReasonView(r.id(), r.label(), r.active(), r.sortOrder());
  }
}
