package com.jovx.api.catalog.service;

import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountItem;
import com.jovx.api.catalog.dto.CatalogDtos.TopDiscountList;
import com.jovx.api.catalog.model.CatalogModels.TopOffer;
import com.jovx.api.catalog.model.TopDiscounts;
import com.jovx.api.catalog.model.TopDiscounts.Offer;
import com.jovx.api.catalog.repository.CatalogRepository;
import com.jovx.api.catalog.service.TopDiscountCache.Candidate;
import com.jovx.api.catalog.service.TopDiscountCache.Candidates;
import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerLookup;
import com.jovx.api.partners.api.PartnerLookup.ListedStore;
import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.*;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.locks.ReentrantLock;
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
 * <p>The eligible candidates come from the shared cache ({@link TopDiscountCache}: dropped on every
 * change, at most one hour old otherwise, one entry per Syrian day). Without the cache, or while it does
 * not answer, they are loaded from the database on every request. The ranking itself is always computed.
 */
@Service
@Profile("local-postgres")
public class TopDiscountService {
  static final ZoneId SYRIA = com.jovx.api.partners.api.PartnerTime.ZONE;
  /** How long a request waits for another one that is already loading before it loads by itself. */
  static final long WAIT_FOR_LOAD_MILLIS = 2000;

  private final CatalogRepository repository;
  private final PartnerLookup partners;
  private final ImageStore images;
  private final TopDiscountCache cache;
  private final Clock clock;
  private final BigDecimal floorPercent;
  private final String floorKey;
  /** Featured partners do not exist yet: their lookup plugs in here, the slot rules are already in place. */
  private final Predicate<UUID> featuredPartner = partner -> false;
  private final ReentrantLock loading = new ReentrantLock();

  public TopDiscountService(CatalogRepository repository, PartnerLookup partners, ImageStore images,
      TopDiscountCache cache, Clock clock,
      @Value("${jovx.catalog.top-discounts.minimum-percent:5}") BigDecimal floorPercent) {
    if (floorPercent.signum() < 0 || floorPercent.compareTo(BigDecimal.valueOf(100)) > 0)
      throw new IllegalStateException("jovx.catalog.top-discounts.minimum-percent must be 0-100");
    this.repository = repository; this.partners = partners; this.images = images; this.cache = cache;
    this.clock = clock; this.floorPercent = floorPercent;
    this.floorKey = floorPercent.stripTrailingZeros().toPlainString();
  }

  /** limit: 1 to 8, the first slots of the same list; an unknown city or one without offers gets every city. */
  public TopDiscountList topDiscounts(UUID cityId, Integer limit) {
    int size = limit == null ? TopDiscounts.SLOTS : limit;
    if (size < 1 || size > TopDiscounts.SLOTS) throw new DomainException(Kind.INVALID, "INVALID_QUERY");
    long day = LocalDate.ofInstant(clock.instant(), SYRIA).toEpochDay();
    var items = rank(candidates(day), cityId, day);
    return new TopDiscountList(List.copyOf(items.subList(0, Math.min(size, items.size()))));
  }

  private List<Candidate> candidates(long day) {
    var cached = cache.read(day, floorKey);
    if (cached.isPresent()) return cached.get().items();
    if (cache.generation().isEmpty()) return load(); // no cache, or it does not answer: straight from the database
    // A miss with a working cache: one request loads and stores, the others wait for it and read its result.
    boolean alone = false;
    try {
      alone = loading.tryLock(WAIT_FOR_LOAD_MILLIS, TimeUnit.MILLISECONDS);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
    }
    if (!alone) return load();
    try {
      cached = cache.read(day, floorKey);
      if (cached.isPresent()) return cached.get().items();
      // The generation is read before the database: a change committed after this point makes the cache
      // drop the write below, so data older than a change the cache was told about is not stored.
      var generation = cache.generation();
      var loaded = load();
      if (generation.isPresent()) cache.store(generation.getAsLong(), new Candidates(day, floorKey, loaded));
      return loaded;
    } finally {
      loading.unlock();
    }
  }

  private List<Candidate> load() {
    var stores = new LinkedHashMap<UUID, ListedStore>();
    partners.listedStores().forEach(s -> stores.put(s.id(), s));
    if (stores.isEmpty()) return List.of();
    var listed = List.copyOf(stores.values());
    List<TopOffer> offers = repository.topOffers(
        listed.stream().map(ListedStore::id).toList(),
        listed.stream().map(ListedStore::minimumDiscountPercent).toList(),
        listed.stream().map(ListedStore::cityId).toList(), floorPercent).stream()
        // The query already applies the floor; the rule is repeated here where it is unit tested.
        .filter(o -> TopDiscounts.reachesFloor(o.product().priceAmount(), o.memberPrice(), floorPercent)).toList();
    if (offers.isEmpty()) return List.of();
    var categories = new HashMap<UUID, String>();
    repository.categories(false).forEach(c -> categories.put(c.id(), c.name()));
    var stored = repository.images(offers.stream().map(o -> o.product().id()).toList());
    return offers.stream().map(o -> {
      var p = o.product();
      return new Candidate(p.id(), p.partnerId(), p.categoryId(), o.cityId(), p.name(), p.storeId(),
          stores.get(p.storeId()).name(), categories.getOrDefault(p.categoryId(), ""), p.priceAmount(), o.memberPrice(),
          p.currency(), stores.get(p.storeId()).tier().earnedPoints(p.points(), p.priceAmount()),
          stored.getOrDefault(p.id(), List.of()).stream().map(i -> i.objectKey()).toList());
    }).toList();
  }

  private List<TopDiscountItem> rank(List<Candidate> candidates, UUID cityId, long day) {
    var byProduct = new HashMap<UUID, Candidate>();
    var inCity = new ArrayList<Offer>();
    var elsewhere = new ArrayList<Offer>();
    for (var c : candidates) {
      byProduct.put(c.productId(), c);
      (c.cityId().equals(cityId) ? inCity : elsewhere)
          .add(new Offer(c.productId(), c.partnerId(), c.categoryId(), c.priceAmount(), c.memberPriceAmount()));
    }
    return TopDiscounts.select(List.of(inCity, elsewhere), featuredPartner, day).stream().map(pick -> {
      var c = byProduct.get(pick.offer().productId());
      return new TopDiscountItem(c.productId(), c.name(), c.storeId(), c.storeName(), c.categoryId(), c.categoryName(),
          c.priceAmount(), c.memberPriceAmount(), c.currency(), TopDiscounts.percent(c.priceAmount(), c.memberPriceAmount()),
          c.points(), c.imageKeys().stream().map(images::publicUrl).toList(), pick.featured());
    }).toList();
  }
}
