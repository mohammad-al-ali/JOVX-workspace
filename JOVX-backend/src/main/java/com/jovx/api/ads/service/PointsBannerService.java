package com.jovx.api.ads.service;

import com.jovx.api.ads.dto.PointsBannerDtos.*;
import com.jovx.api.ads.model.PointsBannerModels.Audience;
import com.jovx.api.ads.model.PointsBannerModels.PointsBanner;
import com.jovx.api.ads.model.PointsBannerRules;
import com.jovx.api.ads.repository.PointsBannerRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.common.storage.UploadsInProgress;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * The single promo banner of the points page and the points store page (owner decisions 2026-12-20). Administration:
 * SUPER_ADMIN, or ADMIN holding {@code ads.manage} (checked again inside every transaction); every change is audited
 * in {@code points_banner_events}. Storage is never called inside a transaction; a replaced or removed image is
 * recorded for removal in the transaction that stops using it.
 */
@Service
@Profile("local-postgres")
public class PointsBannerService {
  static final String PERMISSION = "ads.manage";
  private static final Logger LOG = LoggerFactory.getLogger(PointsBannerService.class);
  private final PointsBannerRepository repository;
  private final AdministrationAccess admin;
  private final ImageStore images;
  private final ImageProcessor processor;
  private final ObjectDeletions deletions;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final UploadsInProgress uploads = new UploadsInProgress();

  public PointsBannerService(PointsBannerRepository repository, AdministrationAccess admin, ImageStore images,
      ImageProcessor processor, ObjectDeletions deletions, @Qualifier("adsTransactions") TransactionTemplate tx,
      Clock clock) {
    this.repository = repository;
    this.admin = admin;
    this.images = images;
    this.processor = processor;
    this.deletions = deletions;
    this.tx = tx;
    this.clock = clock;
  }

  // ---- member ----

  /**
   * What a card holder or a family member sees; visible is false (and nothing else is given) when the banner is off,
   * not yet written, or meant for the other one.
   */
  public MemberPointsBanner forMembers(boolean familyMember) {
    var banner = repository.find();
    if (!banner.visibleTo(familyMember)) return new MemberPointsBanner(false, null, null, null);
    return new MemberPointsBanner(true, banner.title(), banner.text(), imageUrl(banner));
  }

  // ---- administration ----

  public AdminPointsBanner read(UUID actor, UUID sid) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      return view(repository.find());
    });
  }

  /**
   * Replaces the title, the text, the switch and the audience; a request without an audience keeps the stored one. An
   * enabled banner needs both texts (400 INVALID_POINTS_BANNER).
   */
  public AdminPointsBanner save(UUID actor, UUID sid, SavePointsBannerRequest r) {
    String title = PointsBannerRules.normalized(r.title()), text = PointsBannerRules.normalized(r.text());
    if (!PointsBannerRules.fits(title, PointsBannerRules.MAX_TITLE)) throw fail(Kind.INVALID, "INVALID_POINTS_BANNER_TITLE");
    if (!PointsBannerRules.fits(text, PointsBannerRules.MAX_TEXT)) throw fail(Kind.INVALID, "INVALID_POINTS_BANNER_TEXT");
    boolean enabled = Boolean.TRUE.equals(r.enabled());
    if (enabled && (title.isEmpty() || text.isEmpty())) throw fail(Kind.INVALID, "INVALID_POINTS_BANNER");
    Audience asked = r.audience() == null ? null
        : Audience.of(r.audience()).orElseThrow(() -> fail(Kind.INVALID, "INVALID_POINTS_BANNER_AUDIENCE"));
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = repository.lock();
      var now = clock.instant();
      repository.save(title, text, enabled, asked == null ? current.audience() : asked, actor, now);
      repository.audit(actor, enabled ? "BANNER_SAVED_ON" : "BANNER_SAVED_OFF", now);
      return view(repository.find());
    });
  }

  /** Stores the image (JPEG or PNG up to 2 MB, re-encoded as JPEG) and makes it the banner's. One upload at a time per administrator. */
  public AdminPointsBanner uploadImage(UUID actor, UUID sid, byte[] upload) {
    if (!images.configured()) throw fail(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED");
    if (!uploads.tryStart(actor)) throw fail(Kind.CONFLICT, "IMAGE_UPLOAD_IN_PROGRESS");
    try {
      return replaceImage(actor, sid, upload);
    } finally {
      uploads.finish(actor);
    }
  }

  private AdminPointsBanner replaceImage(UUID actor, UUID sid, byte[] upload) {
    tx.executeWithoutResult(s -> admin.require(actor, sid, PERMISSION));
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
    String key = PointsBannerRules.IMAGE_PREFIX + UUID.randomUUID() + ".jpg";
    try {
      images.put(key, processed.bytes(), processed.contentType());
    } catch (RuntimeException e) {
      LOG.warn("Points banner image upload to image storage failed", e);
      deletions.deleteNow(key); // a timed-out upload may still have created the object
      throw fail(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");
    }
    record Replaced(AdminPointsBanner view, String previous) {}
    Replaced result;
    try {
      result = tx.execute(s -> {
        admin.require(actor, sid, PERMISSION);
        var current = repository.lock();
        var now = clock.instant();
        repository.setImage(key, actor, now);
        repository.audit(actor, "BANNER_IMAGE_CHANGED", now);
        if (current.imageKey() != null) deletions.schedule(current.imageKey(), now);
        return new Replaced(view(repository.find()), current.imageKey());
      });
    } catch (DomainException e) {
      deletions.deleteNow(key); // refused by a rule: nothing was written, so the new object is unused
      throw e;
    }
    // Any other failure keeps the object: a failed commit does not prove the row was not written.
    if (result.previous() != null) deletions.deleteNow(result.previous());
    return result.view();
  }

  /** Removes the image; the banner keeps its texts. Asking again when there is none changes nothing. */
  public AdminPointsBanner removeImage(UUID actor, UUID sid) {
    record Removed(AdminPointsBanner view, String previous) {}
    var result = tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = repository.lock();
      if (current.imageKey() == null) return new Removed(view(current), null);
      var now = clock.instant();
      repository.setImage(null, actor, now);
      repository.audit(actor, "BANNER_IMAGE_REMOVED", now);
      deletions.schedule(current.imageKey(), now);
      return new Removed(view(repository.find()), current.imageKey());
    });
    if (result.previous() != null) deletions.deleteNow(result.previous());
    return result.view();
  }

  private AdminPointsBanner view(PointsBanner b) {
    return new AdminPointsBanner(b.title(), b.text(), imageUrl(b), b.enabled(), b.audience().name(), b.visible(),
        b.updatedAt(), b.updatedBy());
  }

  private String imageUrl(PointsBanner b) {
    return b.imageKey() == null ? null : images.publicUrl(b.imageKey());
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
