package com.jovx.api.ads.service;

import com.jovx.api.ads.dto.AdDtos.*;
import com.jovx.api.ads.model.AdModels.*;
import com.jovx.api.ads.model.AdRules;
import com.jovx.api.ads.model.PointsBannerModels.Audience;
import com.jovx.api.ads.repository.AdsRepository;
import com.jovx.api.catalog.api.ProductDirectory;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.common.storage.UploadsInProgress;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerTime;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Administration of ad places and campaigns (owner decisions 2026-12-04). SUPER_ADMIN, or ADMIN holding
 * {@code ads.manage}; the permission is checked again inside every transaction. Every change is audited in
 * {@code ad_admin_events}. Storage is never called inside a transaction; a replaced image is recorded for removal
 * in the transaction that stops using it.
 */
@Service
@Profile("local-postgres")
public class AdAdministrationService {
  static final String PERMISSION = "ads.manage";
  static final int MAX_OFFSET = 10_000, MAX_LIMIT = 100, DEFAULT_LIMIT = 20;
  /** Default counts range: the last 30 Damascus days, today included. */
  static final int DEFAULT_STATS_DAYS = 30;
  private static final Logger LOG = LoggerFactory.getLogger(AdAdministrationService.class);
  private final AdsRepository repository;
  private final AdministrationAccess admin;
  private final PartnerLookup partners;
  private final ProductDirectory products;
  private final ImageStore images;
  private final ImageProcessor processor;
  private final ObjectDeletions deletions;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final UploadsInProgress uploads = new UploadsInProgress();

  public AdAdministrationService(AdsRepository repository, AdministrationAccess admin, PartnerLookup partners,
      ProductDirectory products, ImageStore images, ImageProcessor processor, ObjectDeletions deletions,
      @Qualifier("adsTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository;
    this.admin = admin;
    this.partners = partners;
    this.products = products;
    this.images = images;
    this.processor = processor;
    this.deletions = deletions;
    this.tx = tx;
    this.clock = clock;
  }

  // ---- places ----

  public List<AdPlacementView> placements(UUID actor, UUID sid) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      return repository.placements(clock.instant()).stream().map(AdAdministrationService::view).toList();
    });
  }

  /**
   * Idempotent: asking for the current state changes and records nothing. audience null keeps the stored one; only
   * the points place may be narrowed (400 INVALID_AD_AUDIENCE otherwise).
   */
  public AdPlacementView setPlacement(UUID actor, UUID sid, String code, boolean enabled, String audienceText) {
    var placement = PublicAdsService.placement(code);
    Audience asked = audienceText == null ? null
        : Audience.of(audienceText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_AD_AUDIENCE"));
    if (asked != null && asked != Audience.ALL && placement != Placement.POINTS_TOP)
      throw fail(Kind.INVALID, "INVALID_AD_AUDIENCE");
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = repository.lockPlacement(placement).orElseThrow(() -> fail(Kind.NOT_FOUND, "INVALID_PLACEMENT"));
      var now = clock.instant();
      if (current != enabled) {
        repository.setPlacement(placement, enabled, actor, now);
        repository.audit(null, placement, actor, enabled ? "PLACEMENT_ENABLED" : "PLACEMENT_DISABLED", now);
      }
      if (asked != null && asked != repository.audience(placement).orElse(Audience.ALL)) {
        repository.setAudience(placement, asked, actor, now);
        repository.audit(null, placement, actor, "PLACEMENT_AUDIENCE_" + asked.name(), now);
      }
      return repository.placements(now).stream().filter(p -> p.code() == placement).findFirst()
          .map(AdAdministrationService::view).orElseThrow();
    });
  }

  // ---- campaigns ----

  /** A retry with the same requestId returns the campaign it already created, whatever the body. */
  public AdCampaignView create(UUID actor, UUID sid, CreateAdCampaignRequest r) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var existing = repository.byRequest(r.requestId());
      if (existing.isPresent()) return view(existing.get(), clock.instant());
      var now = clock.instant();
      var d = draft(r.title(), r.subtitle(), r.destinationType(), r.destinationId(), r.placements(), r.startsAt(),
          r.endsAt(), r.priority(), now);
      var c = new Campaign(UUID.randomUUID(), r.requestId(), d.title(), d.subtitle(), null, d.destinationType(),
          d.destinationId(), d.startsAt(), d.endsAt(), d.priority(), CampaignStatus.ACTIVE, d.placements(), actor, now,
          now);
      repository.insert(c);
      repository.audit(c.id(), null, actor, "CAMPAIGN_CREATED", now);
      return view(c, now);
    });
  }

  public AdCampaignView update(UUID actor, UUID sid, UUID id, UpdateAdCampaignRequest r) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = changeable(id);
      var now = clock.instant();
      var d = draft(r.title(), r.subtitle(), r.destinationType(), r.destinationId(), r.placements(), r.startsAt(),
          r.endsAt(), r.priority(), now);
      repository.update(current.id(), d, now);
      repository.audit(current.id(), null, actor, "CAMPAIGN_UPDATED", now);
      return view(repository.campaign(id).orElseThrow(), now);
    });
  }

  /**
   * ACTIVE (resume), PAUSED or ARCHIVED. Asking for the current status changes nothing. ARCHIVED is final: any other
   * status for an archived campaign is 409 AD_CAMPAIGN_ARCHIVED.
   */
  public AdCampaignView setStatus(UUID actor, UUID sid, UUID id, String statusText) {
    var status = CampaignStatus.parse(statusText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_AD_STATUS"));
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = repository.lock(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "AD_CAMPAIGN_NOT_FOUND"));
      var now = clock.instant();
      if (current.status() == status) return view(current, now);
      if (current.status() == CampaignStatus.ARCHIVED) throw fail(Kind.CONFLICT, "AD_CAMPAIGN_ARCHIVED");
      repository.setStatus(id, status, now);
      repository.audit(id, null, actor, switch (status) {
        case ACTIVE -> "CAMPAIGN_RESUMED";
        case PAUSED -> "CAMPAIGN_PAUSED";
        case ARCHIVED -> "CAMPAIGN_ARCHIVED";
      }, now);
      return view(repository.campaign(id).orElseThrow(), now);
    });
  }

  public AdCampaignView campaign(UUID actor, UUID sid, UUID id) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      return view(repository.campaign(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "AD_CAMPAIGN_NOT_FOUND")),
          clock.instant());
    });
  }

  /** Newest first. status: ACTIVE, PAUSED or ARCHIVED; placement: a place code; both optional. */
  public AdCampaignPage list(UUID actor, UUID sid, String statusText, String placementText, Integer offset,
      Integer limit) {
    CampaignStatus status = blank(statusText) ? null
        : CampaignStatus.parse(statusText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_AD_STATUS"));
    Placement placement = blank(placementText) ? null : PublicAdsService.placement(placementText);
    int from = offset == null ? 0 : offset, size = limit == null ? DEFAULT_LIMIT : limit;
    if (from < 0 || from > MAX_OFFSET || size < 1 || size > MAX_LIMIT) throw fail(Kind.INVALID, "INVALID_QUERY");
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var now = clock.instant();
      var page = repository.page(status, placement, from, size);
      return new AdCampaignPage(page.items().stream().map(c -> view(c, now)).toList(), page.total(), from, size);
    });
  }

  /**
   * Views and clicks between two Damascus days, both included (at most 366 days). Defaults: {@code to} today,
   * {@code from} 29 days before {@code to}.
   */
  public AdCampaignStats stats(UUID actor, UUID sid, UUID id, String fromText, String toText) {
    LocalDate end = blank(toText) ? PartnerTime.today(clock) : date(toText);
    LocalDate start = blank(fromText) ? end.minusDays(DEFAULT_STATS_DAYS - 1) : date(fromText);
    if (!AdRules.validRange(start, end)) throw fail(Kind.INVALID, "INVALID_DATE_RANGE");
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.campaign(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "AD_CAMPAIGN_NOT_FOUND"));
      var rows = repository.counts(id, start, end);
      var byPlacement = new EnumMap<Placement, long[]>(Placement.class);
      long views = 0, clicks = 0;
      for (var r : rows) {
        views += r.views();
        clicks += r.clicks();
        var sum = byPlacement.computeIfAbsent(r.placement(), k -> new long[2]);
        sum[0] += r.views();
        sum[1] += r.clicks();
      }
      var placements = byPlacement.entrySet().stream()
          .map(e -> new AdPlacementCount(e.getKey().name(), e.getValue()[0], e.getValue()[1])).toList();
      var days = rows.stream().map(r -> new AdDayCount(r.day(), r.placement().name(), r.views(), r.clicks())).toList();
      return new AdCampaignStats(id, start, end, views, clicks, placements, days);
    });
  }

  // ---- image ----

  /**
   * Stores the image (JPEG or PNG up to 2 MB, re-encoded as JPEG) and makes it the campaign's, replacing any earlier
   * one. One upload at a time per administrator.
   */
  public AdCampaignView uploadImage(UUID actor, UUID sid, UUID id, byte[] upload) {
    if (!images.configured()) throw fail(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED");
    if (!uploads.tryStart(actor)) throw fail(Kind.CONFLICT, "IMAGE_UPLOAD_IN_PROGRESS");
    try {
      return replaceImage(actor, sid, id, upload);
    } finally {
      uploads.finish(actor);
    }
  }

  private AdCampaignView replaceImage(UUID actor, UUID sid, UUID id, byte[] upload) {
    // Refuse before spending CPU or storage; checked again under the row lock when recording.
    tx.executeWithoutResult(s -> {
      admin.require(actor, sid, PERMISSION);
      changeable(id);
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
    String key = "ads/" + id + "/" + UUID.randomUUID() + ".jpg";
    try {
      images.put(key, processed.bytes(), processed.contentType());
    } catch (RuntimeException e) {
      LOG.warn("Ad image upload to image storage failed", e);
      deletions.deleteNow(key); // a timed-out upload may still have created the object
      throw fail(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");
    }
    record Replaced(AdCampaignView view, String previous) {}
    Replaced result;
    try {
      result = tx.execute(s -> {
        admin.require(actor, sid, PERMISSION);
        var current = changeable(id);
        var now = clock.instant();
        repository.setImage(id, key, now);
        repository.audit(id, null, actor, "CAMPAIGN_IMAGE_CHANGED", now);
        if (current.imageKey() != null) deletions.schedule(current.imageKey(), now);
        return new Replaced(view(repository.campaign(id).orElseThrow(), now), current.imageKey());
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

  /** Development storage only; empty for any key the local store does not hold. */
  public Optional<byte[]> localImage(String key) {
    return images.read(key);
  }

  // ---- rules ----

  /** Locks the campaign; archived campaigns are not changed any more. */
  private Campaign changeable(UUID id) {
    var current = repository.lock(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "AD_CAMPAIGN_NOT_FOUND"));
    if (current.status() == CampaignStatus.ARCHIVED) throw fail(Kind.CONFLICT, "AD_CAMPAIGN_ARCHIVED");
    return current;
  }

  CampaignDraft draft(String titleText, String subtitleText, String typeText, UUID destinationId,
      List<String> placementTexts, Instant startsAt, Instant endsAt, Integer priority, Instant now) {
    String title = AdRules.normalized(titleText);
    if (!AdRules.validLine(title, AdRules.MAX_TITLE)) throw fail(Kind.INVALID, "INVALID_AD_TITLE");
    String subtitle = AdRules.normalized(subtitleText);
    if (subtitle != null && subtitle.isEmpty()) subtitle = null;
    if (subtitle != null && !AdRules.validLine(subtitle, AdRules.MAX_SUBTITLE))
      throw fail(Kind.INVALID, "INVALID_AD_SUBTITLE");
    var type = DestinationType.parse(typeText).orElseThrow(() -> fail(Kind.INVALID, "INVALID_AD_DESTINATION"));
    if ((type == DestinationType.NONE) != (destinationId == null)) throw fail(Kind.INVALID, "INVALID_AD_DESTINATION");
    switch (type) {
      case NONE -> { }
      case PARTNER -> {
        var partner = partners.byId(destinationId).orElseThrow(() -> fail(Kind.INVALID, "AD_DESTINATION_NOT_FOUND"));
        if ("TERMINATED".equals(partner.status())) throw fail(Kind.CONFLICT, "AD_PARTNER_TERMINATED");
      }
      case PRODUCT -> products.product(destinationId)
          .orElseThrow(() -> fail(Kind.INVALID, "AD_DESTINATION_NOT_FOUND"));
    }
    if (placementTexts == null || placementTexts.isEmpty()) throw fail(Kind.INVALID, "INVALID_PLACEMENT");
    var placements = EnumSet.noneOf(Placement.class);
    for (var p : placementTexts) placements.add(PublicAdsService.placement(p));
    String window = AdRules.windowError(startsAt, endsAt, now);
    if (window != null) throw fail(Kind.INVALID, window);
    if (priority == null || !AdRules.validPriority(priority)) throw fail(Kind.INVALID, "INVALID_AD_PRIORITY");
    return new CampaignDraft(title, subtitle, type, destinationId, placements, startsAt, endsAt, priority);
  }

  private AdCampaignView view(Campaign c, Instant now) {
    return new AdCampaignView(c.id(), c.title(), c.subtitle(), c.imageKey() == null ? null : images.publicUrl(c.imageKey()),
        c.destinationType().name(), c.destinationId(), c.placements().stream().map(Enum::name).toList(), c.startsAt(),
        c.endsAt(), c.priority(), c.status().name(), AdRules.inForce(c, now), c.createdBy(), c.createdAt(),
        c.updatedAt());
  }

  private static AdPlacementView view(PlacementState p) {
    return new AdPlacementView(p.code().name(), p.enabled(), p.audience().name(), p.updatedAt(),
        p.campaignsInForce());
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
