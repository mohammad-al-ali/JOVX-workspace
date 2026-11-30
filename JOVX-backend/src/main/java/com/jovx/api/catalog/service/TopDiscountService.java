package com.jovx.api.catalog.service;

import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountItem;
import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountList;
import com.jovx.api.catalog.model.CatalogModels.TopOffer;
import com.jovx.api.catalog.model.TopDiscounts;
import com.jovx.api.catalog.model.TopDiscounts.Offer;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Predicate;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/**
 * The Home "Biggest discounts" list for members and guests, ranked here so the apps show it as it is
 * (rules: {@link TopDiscounts}). Offers of the asked city come first; slots that city cannot fill are
 * filled from the other cities. The order follows the calendar day in Syria and is computed from what is
 * eligible now, so a product that sells out or a new partner can change it during the day.
 *
 * <p>The eligible candidates are kept in memory for a short time (5 minutes by default) and dropped when
 * the Syrian day changes; each instance keeps its own copy.
 */
@Service
@Profile("local-postgres")
public class TopDiscountService {
  static final ZoneId SYRIA = ZoneId.of("Asia/Damascus");
  static final Duration RETRY_AFTER_FAILURE = Duration.ofSeconds(15);

  private final CatalogRepository repository;
  private final PartnerLookup partners;
  private final ImageStore images;
  private final Clock clock;
  private final BigDecimal floorPercent;
  private final Duration cache;
  /** Featured partners do not exist yet: their lookup plugs in here, the slot rules are already in place. */
  private final Predicate<UUID> featuredPartner = partner -> false;
  private volatile Snapshot snapshot;

  /** What one load found, and the lists already ranked from it (key: a city with offers, or none). */
  private record Snapshot(Instant expires, long day, List<TopOffer> offers, Map<UUID, ListedStore> stores,
      Map<UUID, String> categories, Map<Optional<UUID>, List<TopDiscountItem>> lists) {}

  public TopDiscountService(CatalogRepository repository, PartnerLookup partners, ImageStore images, Clock clock,
      @Value("${jovx.catalog.top-discounts.minimum-percent:5}") BigDecimal floorPercent,
      @Value("${jovx.catalog.top-discounts.cache:5m}") Duration cache) {
    if (floorPercent.signum() < 0 || floorPercent.compareTo(BigDecimal.valueOf(100)) > 0 || cache.isNegative())
      throw new IllegalStateException("jovx.catalog.top-discounts: minimum-percent must be 0-100 and cache not negative");
    this.repository = repository; this.partners = partners; this.images = images; this.clock = clock;
    this.floorPercent = floorPercent; this.cache = cache;
  }

  /** limit: 1 to 8, the first slots of the same list; an unknown city or one without offers gets every city. */
  public TopDiscountList topDiscounts(UUID cityId, Integer limit) {
    int size = limit == null ? TopDiscounts.SLOTS : limit;
    if (size < 1 || size > TopDiscounts.SLOTS) throw new DomainException(Kind.INVALID, "INVALID_QUERY");
    var current = current();
    var city = Optional.ofNullable(cityId).filter(c -> current.offers().stream().anyMatch(o -> o.cityId().equals(c)));
    var items = current.lists().get(city);
    if (items == null) { // ranked outside the map so its lock never waits on the image query; a repeat is harmless
      var ranked = rank(current, city);
      items = Objects.requireNonNullElse(current.lists().putIfAbsent(city, ranked), ranked);
    }
    return new TopDiscountList(List.copyOf(items.subList(0, Math.min(size, items.size()))));
  }

  private Snapshot current() {
    var known = snapshot;
    Instant now = clock.instant();
    if (fresh(known, now, day(now))) return known;
    synchronized (this) { // one load at a time: waiting requests reuse its result
      now = clock.instant(); // read again: the wait may have crossed midnight
      long day = day(now);
      if (fresh(snapshot, now, day)) return snapshot;
      var last = snapshot;
      try {
        snapshot = load(now, day, cache);
      } catch (RuntimeException e) {
        // The database did not answer. Today's last answer, when there is one, is served a little longer
        // so the requests waiting here do not each retry the failed load in turn.
        if (last == null || last.day() != day) throw e;
        snapshot = new Snapshot(now.plus(RETRY_AFTER_FAILURE), day, last.offers(), last.stores(), last.categories(), last.lists());
      }
      return snapshot;
    }
  }

  private static long day(Instant now) {
    return LocalDate.ofInstant(now, SYRIA).toEpochDay();
  }

  private static boolean fresh(Snapshot s, Instant now, long day) {
    return s != null && s.day() == day && now.isBefore(s.expires());
  }

  private Snapshot load(Instant now, long day, Duration keep) {
    var stores = new LinkedHashMap<UUID, ListedStore>();
    partners.listedStores().forEach(s -> stores.put(s.id(), s));
    var listed = List.copyOf(stores.values());
    List<TopOffer> offers = listed.isEmpty() ? List.of() : repository.topOffers(
        listed.stream().map(ListedStore::id).toList(),
        listed.stream().map(ListedStore::minimumDiscountPercent).toList(),
        listed.stream().map(ListedStore::cityId).toList(), floorPercent).stream()
        // The query already applies the floor; the rule is repeated here where it is unit tested.
        .filter(o -> TopDiscounts.reachesFloor(o.product().priceAmount(), o.memberPrice(), floorPercent)).toList();
    var categories = new HashMap<UUID, String>();
    if (!offers.isEmpty()) repository.categories(false).forEach(c -> categories.put(c.id(), c.name()));
    return new Snapshot(now.plus(keep), day, offers, stores, categories, new ConcurrentHashMap<>());
  }

  private List<TopDiscountItem> rank(Snapshot s, Optional<UUID> city) {
    var byProduct = new HashMap<UUID, TopOffer>();
    var inCity = new ArrayList<Offer>();
    var elsewhere = new ArrayList<Offer>();
    for (var o : s.offers()) {
      var p = o.product();
      byProduct.put(p.id(), o);
      (city.isPresent() && city.get().equals(o.cityId()) ? inCity : elsewhere)
          .add(new Offer(p.id(), p.partnerId(), p.categoryId(), p.priceAmount(), o.memberPrice()));
    }
    var picks = TopDiscounts.select(List.of(inCity, elsewhere), featuredPartner, s.day());
    var stored = repository.images(picks.stream().map(k -> k.offer().productId()).toList());
    return picks.stream().map(k -> {
      var o = byProduct.get(k.offer().productId());
      var p = o.product();
      return new TopDiscountItem(p.id(), p.name(), p.storeId(), s.stores().get(p.storeId()).name(), p.categoryId(),
          s.categories().getOrDefault(p.categoryId(), ""), p.priceAmount(), o.memberPrice(), p.currency(),
          TopDiscounts.percent(p.priceAmount(), o.memberPrice()), p.points(),
          stored.getOrDefault(p.id(), List.of()).stream().map(i -> images.publicUrl(i.objectKey())).toList(),
          k.featured());
    }).toList();
  }
}
