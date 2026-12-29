package com.jovx.api.partners.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.common.storage.UploadsInProgress;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.partners.api.StoreLogoReviewed;
import com.jovx.api.partners.dto.PartnerDtos.StoreLogoView;
import com.jovx.api.partners.model.PartnerModels.Owner;
import com.jovx.api.partners.model.PartnerModels.StoreLogoState;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.security.api.ActorAccess;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.Instant;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The logo of a store (owner decision 2026-12-23). The partner owner submits a logo; it is public only after
 * administration (SUPER_ADMIN or {@code partner.store.manage}) approves it. Until then the store keeps its approved
 * logo, and a store with none shows nothing. Same image pipeline and limits as every upload (JPEG or PNG up to 2 MB,
 * re-encoded as JPEG), storage is never called inside a transaction, and an object that stops being used is recorded
 * for removal in the transaction that stops using it.
 *
 * <p>States ({@code logo_review_status}): NONE, PENDING (a new logo waits), APPROVED (the last submission was
 * approved), REJECTED (refused, with a reason; the object is removed).
 */
@Service
@Profile("local-postgres")
public class StoreLogoService {
  static final String PERMISSION = "partner.store.manage";
  private static final Logger LOG = LoggerFactory.getLogger(StoreLogoService.class);
  private final PartnerRepository repository;
  private final ActorAccess actors;
  private final AdministrationAccess admin;
  private final ImageStore images;
  private final ImageProcessor processor;
  private final ObjectDeletions deletions;
  private final ApplicationEventPublisher events;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final UploadsInProgress uploads = new UploadsInProgress();

  public StoreLogoService(PartnerRepository repository, ActorAccess actors, AdministrationAccess admin,
      ImageStore images, ImageProcessor processor, ObjectDeletions deletions, ApplicationEventPublisher events,
      @Qualifier("partnerTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository;
    this.actors = actors;
    this.admin = admin;
    this.images = images;
    this.processor = processor;
    this.deletions = deletions;
    this.events = events;
    this.tx = tx;
    this.clock = clock;
  }

  // ---- the partner owner ----

  /**
   * Submits a new logo: it waits for administration and replaces a submission that was still waiting. The approved
   * logo, if any, stays public meanwhile. A refused call changes nothing.
   */
  public StoreLogoView submit(UUID actor, UUID sid, UUID store, byte[] upload) {
    if (!images.configured()) throw fail(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED");
    if (!uploads.tryStart(actor)) throw fail(Kind.CONFLICT, "IMAGE_UPLOAD_IN_PROGRESS");
    try {
      return replace(actor, sid, store, upload);
    } finally {
      uploads.finish(actor);
    }
  }

  private StoreLogoView replace(UUID actor, UUID sid, UUID store, byte[] upload) {
    // Refuse before spending CPU or storage; checked again under the row lock when recording.
    tx.executeWithoutResult(s -> state(store, self(actor, sid, false).id()));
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
    String key = "store-logos/" + store + "/" + UUID.randomUUID() + ".jpg";
    try {
      images.put(key, processed.bytes(), processed.contentType());
    } catch (RuntimeException e) {
      LOG.warn("Store logo upload to image storage failed", e);
      deletions.deleteNow(key); // a timed-out upload may still have created the object
      throw fail(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");
    }
    record Replaced(StoreLogoView view, String previous) {}
    Replaced result;
    try {
      result = tx.execute(s -> {
        var owner = self(actor, sid, true);
        var current = state(store, owner.id());
        Instant now = clock.instant();
        repository.submitLogo(store, key, now);
        repository.audit(owner.id(), actor, "STORE_LOGO_SUBMITTED", now);
        if (current.pendingLogoKey() != null) deletions.schedule(current.pendingLogoKey(), now);
        return new Replaced(view(store, new StoreLogoState(current.logoKey(), key, "PENDING", null,
            current.storeName(), current.storeStatus())), current.pendingLogoKey());
      });
    } catch (DomainException e) {
      // Refused by a rule (the store or the account changed meanwhile): nothing was written, so the object is unused.
      deletions.deleteNow(key);
      throw e;
    }
    // Any other failure keeps the object: a failed commit does not prove the row was not written.
    if (result.previous() != null) deletions.deleteNow(result.previous());
    return result.view();
  }

  /**
   * Removes the newest thing, one step per call: a submission that waits (the approved logo stays); else the refusal
   * note (the approved logo stays); else the approved logo. A store with nothing to remove answers its unchanged
   * state. Removed objects are deleted from storage.
   */
  public StoreLogoView remove(UUID actor, UUID sid, UUID store) {
    record Removed(StoreLogoView view, String key) {}
    var result = tx.execute(s -> {
      var owner = self(actor, sid, true);
      var current = state(store, owner.id());
      Instant now = clock.instant();
      String removed, logo = current.logoKey();
      String action;
      if (current.pendingLogoKey() != null) {
        removed = current.pendingLogoKey();
        action = "STORE_LOGO_PENDING_REMOVED";
      } else if ("REJECTED".equals(current.reviewStatus())) {
        removed = null;
        action = "STORE_LOGO_REFUSAL_DISMISSED";
      } else if (logo != null) {
        removed = logo;
        logo = null;
        action = "STORE_LOGO_REMOVED";
      } else {
        return new Removed(view(store, current), null);
      }
      repository.setLogoState(store, logo, null, "NONE", null, now);
      repository.audit(owner.id(), actor, action, now);
      if (removed != null) deletions.schedule(removed, now);
      return new Removed(view(store, new StoreLogoState(logo, null, "NONE", null, current.storeName(),
          current.storeStatus())), removed);
    });
    if (result.key() != null) deletions.deleteNow(result.key());
    return result.view();
  }

  // ---- administration ----

  /**
   * Makes the waiting logo the public one and deletes the one it replaces. {@code seenUrl} is the waiting logo the
   * reviewer saw: another one submitted since is 409 LOGO_CHANGED_RELOAD. Approving again after that logo was
   * approved answers its state again (a retried call); anything else that is not waiting is 409 LOGO_NOT_PENDING.
   * The partner owner is notified.
   */
  public StoreLogoView approve(UUID actor, UUID sid, UUID partner, UUID store, String seenUrl) {
    record Approved(StoreLogoView view, String replaced) {}
    var result = tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var owner = owner(partner);
      var current = adminState(partner, store);
      if (current.pendingLogoKey() == null) {
        if ("APPROVED".equals(current.reviewStatus()) && seenUrl.equals(url(current.logoKey())))
          return new Approved(view(store, current), null);
        throw fail(Kind.CONFLICT, "LOGO_NOT_PENDING");
      }
      requireSeen(current, seenUrl);
      Instant now = clock.instant();
      repository.setLogoState(store, current.pendingLogoKey(), null, "APPROVED", null, now);
      repository.audit(owner.id(), actor, "STORE_LOGO_APPROVED", now);
      if (current.logoKey() != null) deletions.schedule(current.logoKey(), now);
      events.publishEvent(new StoreLogoReviewed(owner.accountId(), store, current.storeName(), true, null));
      return new Approved(view(store, new StoreLogoState(current.pendingLogoKey(), null, "APPROVED", null,
          current.storeName(), current.storeStatus())), current.logoKey());
    });
    if (result.replaced() != null) deletions.deleteNow(result.replaced());
    return result.view();
  }

  /**
   * Refuses the waiting logo with a reason the partner reads; the approved logo stays and the refused object is
   * deleted. A store whose last submission was already refused with the same reason answers its state again;
   * anything else that is not waiting is 409 LOGO_NOT_PENDING, and a logo other than {@code seenUrl} is 409
   * LOGO_CHANGED_RELOAD. The partner owner is notified.
   */
  public StoreLogoView reject(UUID actor, UUID sid, UUID partner, UUID store, String reason, String seenUrl) {
    record Rejected(StoreLogoView view, String removed) {}
    String clean = reason == null ? "" : reason.strip();
    if (clean.isEmpty()) throw fail(Kind.INVALID, "REASON_REQUIRED");
    var result = tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var owner = owner(partner);
      var current = adminState(partner, store);
      if (current.pendingLogoKey() == null) {
        if ("REJECTED".equals(current.reviewStatus()) && clean.equals(current.reviewReason()))
          return new Rejected(view(store, current), null);
        throw fail(Kind.CONFLICT, "LOGO_NOT_PENDING");
      }
      requireSeen(current, seenUrl);
      Instant now = clock.instant();
      repository.setLogoState(store, current.logoKey(), null, "REJECTED", clean, now);
      repository.audit(owner.id(), actor, "STORE_LOGO_REJECTED", now);
      deletions.schedule(current.pendingLogoKey(), now);
      events.publishEvent(new StoreLogoReviewed(owner.accountId(), store, current.storeName(), false, clean));
      return new Rejected(view(store, new StoreLogoState(current.logoKey(), null, "REJECTED", clean,
          current.storeName(), current.storeStatus())), current.pendingLogoKey());
    });
    if (result.removed() != null) deletions.deleteNow(result.removed());
    return result.view();
  }

  /** Development storage only; empty for any key the local store does not hold. */
  public java.util.Optional<byte[]> localImage(String key) {
    return images.read(key);
  }

  // ---- helpers ----

  private Owner self(UUID actor, UUID sid, boolean lock) {
    actors.requireRole(actor, sid, "PARTNER");
    return repository.activeOwner(actor, lock).orElseThrow(() -> fail(Kind.FORBIDDEN, "FORBIDDEN"));
  }

  private Owner owner(UUID partner) {
    return repository.lockOwner(partner).orElseThrow(() -> fail(Kind.NOT_FOUND, "PARTNER_NOT_FOUND"));
  }

  /** Locks the store when it belongs to the partner. */
  private StoreLogoState state(UUID store, UUID partner) {
    return repository.lockStoreLogo(store, partner).orElseThrow(() -> fail(Kind.NOT_FOUND, "STORE_NOT_FOUND"));
  }

  private StoreLogoState adminState(UUID partner, UUID store) {
    if (repository.findOwner(partner).isEmpty()) throw fail(Kind.NOT_FOUND, "PARTNER_NOT_FOUND");
    return state(store, partner);
  }

  /** A decision applies only to the waiting logo the reviewer saw; each submission has its own address. */
  private void requireSeen(StoreLogoState current, String seenUrl) {
    if (!seenUrl.equals(url(current.pendingLogoKey()))) throw fail(Kind.CONFLICT, "LOGO_CHANGED_RELOAD");
  }

  private StoreLogoView view(UUID store, StoreLogoState s) {
    return new StoreLogoView(store, url(s.logoKey()), url(s.pendingLogoKey()), s.reviewStatus(), s.reviewReason());
  }

  private String url(String key) {
    return key == null ? null : images.publicUrl(key);
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
