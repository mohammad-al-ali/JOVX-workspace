package com.jovx.api.ads.service;

import com.jovx.api.ads.dto.AdDtos.*;
import com.jovx.api.ads.model.AdModels.*;
import com.jovx.api.ads.model.AdRules;
import com.jovx.api.ads.model.PointsBannerModels.Audience;
import com.jovx.api.ads.repository.AdsRepository;
import com.jovx.api.catalog.api.ProductDirectory;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerTime;
import com.jovx.api.security.api.ActionLimits;
import java.text.Collator;
import java.time.Clock;
import java.time.Duration;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * What the member app shows in a place, and the view and click counts it reports. Public: no account, no personal data.
 *
 * <p>Counting is kept cheap to abuse-proof: only a campaign in force in that place (and the place on) is counted, each
 * event id counts once (a retried call is a no-op), and every campaign, place and event type has a shared ceiling of
 * {@link #MAX_EVENTS_PER_MINUTE} counted events a minute. Callers are not told apart (no address or device is kept),
 * so the counts are indicative, not billing grade.
 */
@Service
@Profile("local-postgres")
public class PublicAdsService {
  static final int MAX_EVENTS_PER_MINUTE = 600;
  static final Duration EVENT_WINDOW = Duration.ofMinutes(1);
  private final AdsRepository repository;
  private final PartnerLookup partners;
  private final ProductDirectory products;
  private final ImageStore images;
  private final ActionLimits limits;
  private final TransactionTemplate tx;
  private final Clock clock;

  public PublicAdsService(AdsRepository repository, PartnerLookup partners, ProductDirectory products,
      ImageStore images, ActionLimits limits, @Qualifier("adsTransactions") TransactionTemplate tx, Clock clock) {
    this.repository = repository;
    this.partners = partners;
    this.products = products;
    this.images = images;
    this.limits = limits;
    this.tx = tx;
    this.clock = clock;
  }

  /**
   * The ads of one place in display order, at most {@link AdRules#MAX_ITEMS}. A campaign whose destination is no
   * longer open to members (partner not active or without a listed store, product hidden or deleted) is left out.
   */
  public PublicAdList ads(String placementText) {
    var placement = placement(placementText);
    // The points place is for signed-in members only: see forMember.
    if (placement == Placement.POINTS_TOP) return new PublicAdList(List.of());
    return inPlace(placement);
  }

  /** The points place as a card holder or a family member sees it: empty when it is not meant for them. */
  public PublicAdList pointsAds(boolean familyMember) {
    if (!repository.audience(Placement.POINTS_TOP).orElse(Audience.ALL).includes(familyMember))
      return new PublicAdList(List.of());
    return inPlace(Placement.POINTS_TOP);
  }

  private PublicAdList inPlace(Placement placement) {
    var now = clock.instant();
    var candidates = repository.inForce(placement, now).stream().filter(c -> AdRules.inForce(c, now)).toList();
    var ordered = AdRules.order(candidates, PartnerTime.today(clock).toEpochDay(), Integer.MAX_VALUE);
    Map<UUID, UUID> partnerStores = null;
    var items = new ArrayList<PublicAd>();
    for (var c : ordered) {
      if (items.size() >= AdRules.MAX_ITEMS) break;
      String imageUrl = images.publicUrl(c.imageKey());
      if (imageUrl == null) continue;
      UUID destinationId = null, storeId = null;
      switch (c.destinationType()) {
        case NONE -> { }
        case PARTNER -> {
          if (partnerStores == null) partnerStores = firstStores();
          storeId = partnerStores.get(c.destinationId());
          if (storeId == null) continue;
          destinationId = storeId;
        }
        case PRODUCT -> {
          var product = products.product(c.destinationId()).filter(ProductDirectory.ProductRef::visibleToMembers);
          if (product.isEmpty()) continue;
          destinationId = product.get().id();
          storeId = product.get().storeId();
        }
      }
      items.add(new PublicAd(c.id(), placement.name(), c.title(), c.subtitle(), imageUrl, c.destinationType().name(),
          destinationId, storeId));
    }
    return new PublicAdList(List.copyOf(items));
  }

  /**
   * Counts one view or click. A repeated event id is accepted and counted once. 404 AD_NOT_IN_FORCE when the
   * campaign is not in force in that place right now (or the place is off).
   */
  public void record(AdEventRequest request) {
    var placement = placement(request.placement());
    var type = EventType.parse(request.type()).orElseThrow(() -> fail(Kind.INVALID, "INVALID_AD_EVENT"));
    tx.executeWithoutResult(s -> {
      var now = clock.instant();
      boolean inForce = repository.inForce(placement, now).stream()
          .anyMatch(c -> c.id().equals(request.campaignId()) && AdRules.inForce(c, now));
      if (!inForce) throw fail(Kind.NOT_FOUND, "AD_NOT_IN_FORCE");
      if (!repository.recordReceipt(request.eventId(), now)) return;
      long wait = limits.reserve(
          "ad-event:" + request.campaignId() + ":" + placement.name() + ":" + type.name(), MAX_EVENTS_PER_MINUTE,
          EVENT_WINDOW);
      // Thrown inside the transaction, so the receipt is rolled back and a later retry is counted.
      if (wait > 0) throw DomainException.rateLimited("AD_EVENTS_RATE_LIMITED", wait);
      repository.count(request.campaignId(), placement, PartnerTime.today(clock), type);
    });
  }

  /** The store each partner's ads open: its first listed store by Arabic name, then id. */
  private Map<UUID, UUID> firstStores() {
    var collator = Collator.getInstance(Locale.forLanguageTag("ar"));
    var stores = new ArrayList<>(partners.listedStores());
    stores.sort(Comparator.comparing(PartnerLookup.ListedStore::name, collator)
        .thenComparing(PartnerLookup.ListedStore::id));
    var first = new HashMap<UUID, UUID>();
    for (var s : stores) first.putIfAbsent(s.partnerId(), s.id());
    return first;
  }

  static Placement placement(String text) {
    return Placement.parse(text).orElseThrow(() -> fail(Kind.INVALID, "INVALID_PLACEMENT"));
  }

  static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
