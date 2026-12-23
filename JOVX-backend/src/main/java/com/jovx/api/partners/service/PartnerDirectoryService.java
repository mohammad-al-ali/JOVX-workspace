package com.jovx.api.partners.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.partners.api.PartnerRatingSummaries;
import com.jovx.api.partners.api.PartnerRatingSummaries.RatingSummary;
import com.jovx.api.partners.api.PartnerTier;
import com.jovx.api.partners.api.StoreProductSearch;
import com.jovx.api.partners.dto.PartnerDtos.FeaturedPartnerItem;
import com.jovx.api.partners.dto.PartnerDtos.FeaturedPartnerList;
import com.jovx.api.partners.dto.PartnerDtos.PublicStoreItem;
import com.jovx.api.partners.dto.PartnerDtos.PublicStorePage;
import com.jovx.api.partners.model.PartnerModels.DirectoryRow;
import com.jovx.api.partners.model.PartnerModels.DirectoryStore;
import com.jovx.api.partners.model.PartnerModels.PublicStore;
import com.jovx.api.partners.model.PartnerModels.StoreHours;
import com.jovx.api.partners.model.PartnerTiers;
import com.jovx.api.partners.model.StoreOpening;
import com.jovx.api.partners.repository.PartnerRepository;
import java.time.Clock;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/** Guest and member browsing of stores: the old flat list, the tier-ordered list and the Home featured section. */
@Service
@Profile("local-postgres")
public class PartnerDirectoryService {
  static final int MAX_TEXT = 100, DEFAULT_LIMIT = 20, MAX_LIMIT = 50, MAX_OFFSET = 10_000, MAX_FEATURED = 6;
  private final PartnerRepository repository;
  private final StoreProductSearch products;
  private final PartnerRatingSummaries ratings;
  private final Clock clock;
  private final ImageStore images;

  public PartnerDirectoryService(
      PartnerRepository repository, StoreProductSearch products, PartnerRatingSummaries ratings, Clock clock,
      ImageStore images) {
    this.images = images;
    this.repository = repository;
    this.products = products;
    this.ratings = ratings;
    this.clock = clock;
  }

  /** Active stores of active partners; the discount shown is the partner-wide minimum. */
  public List<PublicStore> publicDirectory(java.util.UUID city) {
    return repository.publicDirectory(city).stream()
        .map(s -> new PublicStore(s.id(), s.name(), s.category(), s.discountPercent(), s.contactPhone(), s.cityId(),
            s.cityName(), s.addressName(), s.addressDetails(), s.latitude(), s.longitude(), s.description(),
            s.hours(), url(s.logoUrl()), s.instagramUrl(), s.facebookUrl(), s.websiteUrl()))
        .toList();
  }

  /**
   * The public stores list. DEFAULT sort, and any search, city or category filter without an explicit sort, show
   * gold, silver, bronze, then regular, with daily turns inside each tier. An explicit sort (NEAREST,
   * DISCOUNT_DESC, NAME, RANDOM) is kept exactly, with no tier priority and no turns.
   */
  public PublicStorePage stores(
      String text, UUID cityId, UUID categoryId, String tier, String sort, Double lat, Double lng,
      Integer offset, Integer limit) {
    return stores(text, cityId, categoryId, tier, sort, lat, lng, offset, limit, null);
  }

  /**
   * As above, and {@code openNow} "true" keeps only the stores open at this moment on the Damascus clock
   * ({@link StoreOpening}); a store with no hours is left out. Null, blank or "false" filters nothing; any other text
   * is INVALID_QUERY. The filter applies before ordering and paging, so total counts the open stores.
   */
  public PublicStorePage stores(
      String text, UUID cityId, UUID categoryId, String tier, String sort, Double lat, Double lng,
      Integer offset, Integer limit, String openNow) {
    return stores(text, cityId, categoryId, tier, sort, lat, lng, offset, limit, openNow, null);
  }

  /**
   * As above, with the seed of the RANDOM sort: an integer from 0 to 2147483647 given as text. RANDOM needs it; with
   * any other sort it is ignored but must still be in range. A missing, out of range or non-integer seed where it is
   * needed or given is INVALID_QUERY.
   */
  public PublicStorePage stores(
      String text, UUID cityId, UUID categoryId, String tier, String sort, Double lat, Double lng,
      Integer offset, Integer limit, String openNow, String seed) {
    return list(null, false, text, cityId, categoryId, tier, sort, lat, lng, offset, limit, openNow, seed);
  }

  /**
   * {@link #stores} for a signed-in account, already authorized by the caller ({@link MemberPartnerService}): every
   * item says whether the account marked its partner (all stores of a favourite partner are favourites), and
   * favouritesOnly narrows the list to those stores before the order and the paging, as the tier and openNow filters
   * do, so total counts the narrowed list. Everything else is the same.
   *
   * @param favourites the partners the account marked, whatever their status
   */
  PublicStorePage memberStores(
      Set<UUID> favourites, boolean favouritesOnly, String text, UUID cityId, UUID categoryId, String tier,
      String sort, Double lat, Double lng, Integer offset, Integer limit, String openNow, String seed) {
    return list(Objects.requireNonNull(favourites), favouritesOnly, text, cityId, categoryId, tier, sort, lat, lng,
        offset, limit, openNow, seed);
  }

  /** viewerFavourites null: a guest, or a route that does not tell favourites; the flag is then left out. */
  private PublicStorePage list(
      Set<UUID> viewerFavourites, boolean favouritesOnly, String text, UUID cityId, UUID categoryId, String tier,
      String sort, Double lat, Double lng, Integer offset, Integer limit, String openNow, String seedText) {
    boolean onlyOpen = openNow(openNow);
    String q = text == null || text.isBlank() ? null : text.strip();
    if (q != null && (q.length() > MAX_TEXT || q.chars().anyMatch(c -> c < 0x20 || c == 0x7F))) throw invalid();
    String filter = tier == null || tier.isBlank() ? null : tier;
    if (filter != null && !Set.of("FEATURED", "GOLD", "SILVER", "BRONZE", "REGULAR").contains(filter)) throw invalid();
    String order = sort == null || sort.isBlank() ? "DEFAULT" : sort;
    if (!Set.of("DEFAULT", "NEAREST", "DISCOUNT_DESC", "NAME", "RANDOM").contains(order)) throw invalid();
    Long seed = seed(seedText);
    if ("RANDOM".equals(order) && seed == null) throw invalid();
    checkPosition(lat, lng);
    if ("NEAREST".equals(order) && lat == null) throw invalid();
    int from = offset == null ? 0 : offset, size = limit == null ? DEFAULT_LIMIT : limit;
    if (from < 0 || from > MAX_OFFSET || size < 1 || size > MAX_LIMIT) throw invalid();

    var today = PartnerTiers.today(clock);
    var selling = q == null ? Set.<UUID>of() : products.storesSelling(q);
    var rows = rows(repository.directoryRows(q, cityId, categoryId, selling), today);
    if (viewerFavourites != null && favouritesOnly)
      rows = rows.stream().filter(r -> viewerFavourites.contains(r.partnerId())).toList();
    if (filter != null) {
      var wanted = rows.stream().filter(r -> "FEATURED".equals(filter) ? r.tier().featured()
          : r.tier() == PartnerTier.valueOf(filter)).toList();
      rows = wanted;
    }
    Map<UUID, List<StoreHours>> allHours = null;
    if (onlyOpen) {
      var weeks = repository.hoursOf(rows.stream().map(DirectoryStore::id).toList());
      rows = rows.stream().filter(r -> StoreOpening.openNow(weeks.getOrDefault(r.id(), List.of()), clock)).toList();
      allHours = weeks;
    }
    List<DirectoryStore> ordered = switch (order) {
      case "NEAREST" -> sorted(rows, Comparator.comparing((DirectoryStore r) -> distance(r, lat, lng),
          Comparator.nullsLast(Comparator.naturalOrder())));
      case "DISCOUNT_DESC" -> sorted(rows, Comparator.comparing(DirectoryStore::discountPercent).reversed());
      case "NAME" -> sorted(rows, PartnerTiers.nameOrder());
      case "RANDOM" -> PartnerTiers.shuffled(rows, seed);
      default -> PartnerTiers.order(rows, today.toEpochDay());
    };
    var page = ordered.stream().skip(from).limit(size).toList();
    var hours = allHours != null ? allHours : repository.hoursOf(page.stream().map(DirectoryStore::id).toList());
    var rated = ratingsOf(page.stream().map(DirectoryStore::partnerId).toList());
    var items = page.stream().map(r -> item(r, hours.getOrDefault(r.id(), List.of()), rated.get(r.partnerId()),
        viewerFavourites == null ? null : viewerFavourites.contains(r.partnerId()), lat, lng)).toList();
    return new PublicStorePage(ordered.size(), from, size, today, items);
  }

  /**
   * One store, exactly as the list shows it: the same item, for a store the list would show (active store of an
   * active partner). An unknown id and a store the list never shows are STORE_NOT_FOUND. lat and lng come together,
   * are checked as in the list, and fill distanceMeters; without them it is null. Reads that one store, its hours
   * and its partner's rating, not the whole directory.
   */
  public PublicStoreItem store(UUID id, Double lat, Double lng) {
    checkPosition(lat, lng);
    var stored = repository.directoryRow(Objects.requireNonNull(id))
        .orElseThrow(() -> new DomainException(Kind.NOT_FOUND, "STORE_NOT_FOUND"));
    var row = rows(List.of(stored), PartnerTiers.today(clock)).getFirst();
    var hours = repository.hoursOf(List.of(row.id())).getOrDefault(row.id(), List.of());
    return item(row, hours, ratingsOf(List.of(row.partnerId())).get(row.partnerId()), null, lat, lng);
  }

  /** The one place a directory store becomes an item, for the list and for the single-store read. */
  private PublicStoreItem item(
      DirectoryStore r, List<StoreHours> hours, RatingSummary rating, Boolean favourite, Double lat, Double lng) {
    return new PublicStoreItem(r.id(), r.name(), r.categoryId(), r.category(),
        r.discountPercent(), r.tier().name(), r.tier().pointsPercent(), url(r.logoKey()), r.contactPhone(),
        r.partnerContactPhone(), r.instagramUrl(), r.facebookUrl(), r.websiteUrl(), r.cityId(), r.cityName(), r.addressName(), r.addressDetails(), r.latitude(),
        r.longitude(), r.description(), hours, lat == null ? null : distance(r, lat, lng), r.partnerId(),
        rating == null ? null : rating.average(), rating == null ? 0 : rating.count(), favourite);
  }

  /**
   * Home section: up to three gold partners, one card each, in the same order as the stores list. A limit up to six
   * is still accepted so app versions that asked for six keep working; never more than three come back.
   */
  public FeaturedPartnerList featuredPartners(UUID cityId, Integer limit) {
    return featuredPartners(cityId, limit, null, null);
  }

  /**
   * As above, with the position of the viewer (checked like the stores list: both or neither, in range, else
   * INVALID_QUERY). The position never changes which partners come back or their order: it only fills
   * distanceMeters, the distance to the nearest of the stores the card stands for (the partner's listed stores in the
   * chosen city, or in all) that have a map point; null without a position or when none of them has one.
   */
  public FeaturedPartnerList featuredPartners(UUID cityId, Integer limit, Double lat, Double lng) {
    int size = limit == null ? PartnerTiers.HOME_SECTION : limit;
    if (size < 1 || size > MAX_FEATURED) throw invalid();
    checkPosition(lat, lng);
    var today = PartnerTiers.today(clock);
    var rows = rows(repository.directoryRows(null, cityId, null, Set.of()), today);
    var featured = PartnerTiers.featuredPartners(rows, today.toEpochDay(), size);
    var rated = ratingsOf(featured.stream().map(c -> c.store().partnerId()).toList());
    var cards = featured.stream().map(c -> {
      var rating = rated.get(c.store().partnerId());
      return new FeaturedPartnerItem(c.store().id(), c.store().name(), c.store().categoryId(),
          c.store().category(), c.store().discountPercent(), c.store().tier().name(),
          c.store().tier().pointsPercent(), url(c.store().logoKey()), c.store().cityId(), c.store().cityName(), c.storeCount(),
          c.store().partnerId(), rating == null ? null : rating.average(), rating == null ? 0 : rating.count(),
          nearest(rows, c.store().partnerId(), lat, lng), c.store().partnerContactPhone());
    }).toList();
    return new FeaturedPartnerList(cards);
  }

  /** Metres to the closest store of the partner among the rows that has a map point; null when none has one. */
  private static Integer nearest(List<DirectoryStore> rows, UUID partner, Double lat, Double lng) {
    if (lat == null) return null;
    return rows.stream().filter(r -> partner.equals(r.partnerId())).map(r -> distance(r, lat, lng))
        .filter(Objects::nonNull).min(Comparator.naturalOrder()).orElse(null);
  }

  /** The viewer's position: both or neither, latitude within 90 and longitude within 180, else INVALID_QUERY. */
  private static void checkPosition(Double lat, Double lng) {
    if ((lat == null) != (lng == null)) throw invalid();
    if (lat != null && (lat.isNaN() || lng.isNaN() || Math.abs(lat) > 90 || Math.abs(lng) > 180)) throw invalid();
  }

  /** One read for the page; nothing to read for an empty page. */
  private Map<UUID, RatingSummary> ratingsOf(List<UUID> partners) {
    var distinct = new LinkedHashSet<>(partners);
    return distinct.isEmpty() ? Map.of() : ratings.summaries(distinct);
  }

  /** Stored rows with the tier in force today. */
  static List<DirectoryStore> rows(List<DirectoryRow> stored, java.time.LocalDate today) {
    return stored.stream().map(r -> {
      var tier = PartnerTiers.effective(r.tier(), r.tierUntil(), today);
      return new DirectoryStore(r.id(), r.partnerId(), r.name(), r.categoryId(), r.category(),
          r.discountPercent(), tier, tier.featured() ? r.tierSince() : null, r.contactPhone(), r.cityId(),
          r.cityName(), r.addressName(), r.addressDetails(), r.latitude(), r.longitude(), r.description(),
          r.partnerContactPhone(), r.logoKey(), r.instagramUrl(), r.facebookUrl(), r.websiteUrl());
    }).toList();
  }

  /** Explicit sorts: the given order first, then store name (Arabic collation) and id; no tier priority. */
  private static List<DirectoryStore> sorted(List<DirectoryStore> rows, Comparator<DirectoryStore> first) {
    var copy = new ArrayList<>(rows);
    copy.sort(first.thenComparing(PartnerTiers.nameOrder()));
    return copy;
  }

  /** Metres from the given point; null for a store with no map point. */
  private static Integer distance(DirectoryStore r, Double lat, Double lng) {
    if (lat == null || r.latitude() == null || r.longitude() == null) return null;
    return PartnerTiers.haversine(lat, lng, r.latitude().doubleValue(), r.longitude().doubleValue());
  }

  /** Null when absent or blank; otherwise digits only, 0 to 2147483647, or INVALID_QUERY. */
  private static Long seed(String value) {
    if (value == null || value.isBlank()) return null;
    if (!value.matches("[0-9]{1,10}")) throw invalid();
    long seed = Long.parseLong(value);
    if (seed > PartnerTiers.MAX_SEED) throw invalid();
    return seed;
  }

  /** "true" or "false" exactly (or nothing); anything else is INVALID_QUERY. */
  private static boolean openNow(String value) {
    if (value == null || value.isBlank() || "false".equals(value)) return false;
    if ("true".equals(value)) return true;
    throw invalid();
  }

  /** The public URL of an approved logo object, or null (no logo, or image storage not configured). */
  private String url(String key) {
    return key == null ? null : images.publicUrl(key);
  }

  private static DomainException invalid() {
    return new DomainException(Kind.INVALID, "INVALID_QUERY");
  }
}
