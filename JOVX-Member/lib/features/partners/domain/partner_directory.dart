import '../../catalog/data/catalog_repository.dart';

/// A partner's paid tier, as the server reports it. Regular partners have none.
enum PartnerTier {
  gold,
  silver,
  bronze;

  static PartnerTier? parse(String? raw) => switch (raw?.trim().toUpperCase()) {
    'GOLD' => gold,
    'SILVER' => silver,
    'BRONZE' => bronze,
    _ => null,
  };
}

/// One store of the public directory (`GET /public/stores`).
class DirectoryStore {
  final String id;
  final String name;
  final String category;
  final double discountPercent;
  final PartnerTier? tier;
  final String cityName;
  final String addressName;

  /// The extra directions the store gave for its address («بجانب …»); empty
  /// when it gave none.
  final String addressDetails;
  final String contactPhone;

  /// The partner's contact phone in E.164 form (`+963944123456`), the same on
  /// every store of one partner; empty when the partner has none. Never the
  /// partner's login phone. The only number a WhatsApp button may use.
  final String whatsappPhone;
  final String description;
  final String? logoUrl;

  /// The store's own links, empty when it gave none. The server checks them.
  final String instagramUrl;
  final String facebookUrl;
  final String websiteUrl;
  final double? latitude;
  final double? longitude;

  /// Set by the server only when the member's location was sent.
  final int? distanceMeters;

  /// The partner the store belongs to, as the Spring API knows it. Null from
  /// a server older than the partner ratings release.
  final String? partnerId;

  /// The partner's public rating; no average while nobody has rated it.
  final double? ratingAverage;
  final int ratingCount;

  const DirectoryStore({
    required this.id,
    required this.name,
    this.category = '',
    this.discountPercent = 0,
    this.tier,
    this.cityName = '',
    this.addressName = '',
    this.addressDetails = '',
    this.contactPhone = '',
    this.whatsappPhone = '',
    this.description = '',
    this.logoUrl,
    this.instagramUrl = '',
    this.facebookUrl = '',
    this.websiteUrl = '',
    this.latitude,
    this.longitude,
    this.distanceMeters,
    this.partnerId,
    this.ratingAverage,
    this.ratingCount = 0,
  });

  double? get distanceKm =>
      distanceMeters == null ? null : distanceMeters! / 1000;

  /// The server placed the store on the map: both coordinates are there and
  /// are a real place on the earth.
  bool get hasLocation =>
      latitude != null &&
      longitude != null &&
      latitude!.isFinite &&
      longitude!.isFinite &&
      latitude! >= -90 &&
      latitude! <= 90 &&
      longitude! >= -180 &&
      longitude! <= 180;

  /// City and address as one line, empty when the store has neither.
  String get placeLabel => [
    cityName,
    addressName,
  ].where((part) => part.trim().isNotEmpty).join(' — ');
}

class DirectoryPage {
  final List<DirectoryStore> items;
  final int total;

  const DirectoryPage(this.items, {required this.total});
}

/// The server answering does not know the directory yet (it is older than the
/// partner tiers release), so the app keeps the legacy partner list.
class PartnerDirectoryUnavailable implements Exception {
  const PartnerDirectoryUnavailable();
}

/// A store category as administration manages it
/// (`GET /public/store-categories`): only visible categories that have listed
/// stores, in administration's order.
class StoreCategory {
  final String id;
  final String name;
  final String? iconUrl;
  final int storeCount;

  const StoreCategory({
    required this.id,
    required this.name,
    this.iconUrl,
    this.storeCount = 0,
  });
}

/// How the server orders the stores. The page offers exactly these three, in
/// this order (owner decision 2026-12-14).
enum DirectorySort {
  /// "الكل" in the sheet. On the page's original state the server shuffles the
  /// partners with the listing's seed; anywhere else it is the server's own
  /// order: gold, silver, bronze, then regular, with daily turns inside each
  /// tier. See [DirectoryFilters.isRandomListing].
  recommended,

  /// Needs the member's location.
  nearest,
  discount,
}

/// Which tiers the list keeps. The «مميزون» chip is the only way to narrow by
/// tier (owner decision 2026-12-14).
enum DirectoryTierFilter { any, featured }

/// What the member asked the partners list for. Everything here is applied by
/// the server.
class DirectoryFilters {
  /// The largest seed the server accepts for `sort=RANDOM`.
  static const maxSeed = 2147483647;

  /// Search text: store name, category or product name.
  final String text;
  final String? categoryId;
  final DirectoryTierFilter tier;
  final DirectorySort sort;

  /// Only the partners the signed-in account marked as favourites. The server
  /// knows them, so this is asked of the member's route, not narrowed here.
  final bool favouritesOnly;

  const DirectoryFilters({
    this.text = '',
    this.categoryId,
    this.tier = DirectoryTierFilter.any,
    this.sort = DirectorySort.recommended,
    this.favouritesOnly = false,
  });

  /// The one place that says whether the partners come in a random order that
  /// changes with every refresh (owner decision 2026-12-14): the page's
  /// original state, that is «الكل» with the «الكل» order, no search text and
  /// favourites off. Every other list keeps the server's own order.
  bool get isRandomListing =>
      text.trim().isEmpty &&
      categoryId == null &&
      tier == DirectoryTierFilter.any &&
      !favouritesOnly &&
      sort == DirectorySort.recommended;

  /// The list comes in the server's default order, which groups the partners
  /// by tier (gold, silver, bronze, regular): the only lists that may show a
  /// heading per tier. The random list and the nearest and discount orders
  /// mix the tiers.
  bool get isTierOrdered =>
      sort == DirectorySort.recommended && !isRandomListing;

  DirectoryFilters copyWith({
    String? text,
    String? Function()? categoryId,
    DirectoryTierFilter? tier,
    DirectorySort? sort,
    bool? favouritesOnly,
  }) => DirectoryFilters(
    text: text ?? this.text,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    tier: tier ?? this.tier,
    sort: sort ?? this.sort,
    favouritesOnly: favouritesOnly ?? this.favouritesOnly,
  );

  @override
  bool operator ==(Object other) =>
      other is DirectoryFilters &&
      other.text == text &&
      other.categoryId == categoryId &&
      other.tier == tier &&
      other.sort == sort &&
      other.favouritesOnly == favouritesOnly;

  @override
  int get hashCode => Object.hash(text, categoryId, tier, sort, favouritesOnly);
}

abstract interface class PartnerDirectoryRepository {
  /// The longest search text the server accepts.
  static const maxQueryLength = 100;

  /// One page of stores, [limit] of them from [offset] (the repository's own
  /// page size when null). Without [filters] the server's own order: gold,
  /// silver, bronze, then regular, with the daily turns inside each tier.
  ///
  /// [seed] (0 to [DirectoryFilters.maxSeed]) makes the page one of a random
  /// listing, but only when [filters] are [DirectoryFilters.isRandomListing]:
  /// the same seed gives the same order, so every page of one listing carries
  /// the same one. Without a seed, or with other filters, it is ignored and
  /// the server's own order stands.
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  });

  /// The visible store categories, in administration's order.
  Future<List<StoreCategory>> categories();

  /// One store (`GET /public/stores/{id}`): the same store the list shows.
  /// Null when the server has no such store (unknown, or one the list never
  /// shows); any other failure throws, so "no such store" and "could not
  /// look" stay apart. [latitude] and [longitude], the member's position, are
  /// sent only when both are known, and only make the server add the
  /// distance.
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  });
}

/// A grid card fed by the directory: the partner to show and open, plus what
/// only the directory knows.
class DirectoryEntry {
  final PartnerSummary partner;
  final PartnerTier? tier;
  final double? distanceKm;

  /// The Spring partner behind the card; [partner] may carry a legacy id.
  final String? partnerId;
  final double? ratingAverage;
  final int ratingCount;

  /// The Spring stores shown as this one card, in the server's order. They are
  /// the source of every place of the partner (address, coordinates,
  /// distance); the legacy [partner]'s branches are only its old catalog data.
  final List<DirectoryStore> stores;

  const DirectoryEntry({
    required this.partner,
    required this.tier,
    required this.distanceKm,
    this.partnerId,
    this.ratingAverage,
    this.ratingCount = 0,
    this.stores = const [],
  });

  /// The ids of [stores].
  List<String> get storeIds => [for (final store in stores) store.id];

  /// The stores the server placed on the map.
  List<DirectoryStore> get locatedStores => [
    for (final store in stores)
      if (store.hasLocation) store,
  ];
}

/// Turns directory stores into grid entries, in the server's order.
///
/// Store pictures and the partner page still come from the legacy catalog, so a
/// store that matches a legacy partner (by branch id, partner id or name) shows
/// that partner. Several stores of one partner become one entry at the nearest
/// of their distances.
List<DirectoryEntry> directoryEntries(
  List<DirectoryStore> stores,
  List<PartnerSummary> legacy,
) {
  final byBranch = <String, PartnerSummary>{};
  final byId = <String, PartnerSummary>{};
  final byName = <String, PartnerSummary>{};
  for (final partner in legacy) {
    byId[partner.id] = partner;
    byName.putIfAbsent(_nameKey(partner.name), () => partner);
    for (final branch in partner.branches) {
      if (branch.id.isNotEmpty) byBranch[branch.id] = partner;
    }
  }

  final entries = <String, DirectoryEntry>{};
  // Cards whose stores belong to more than one Spring partner.
  final mixed = <String>{};
  for (final store in stores) {
    final partner = _withStoreFields(
      byBranch[store.id] ??
          byId[store.id] ??
          byName[_nameKey(store.name)] ??
          _fromStore(store),
      store,
    );
    final earlier = entries[partner.id];
    if (earlier == null) {
      entries[partner.id] = DirectoryEntry(
        partner: partner,
        tier: store.tier,
        distanceKm: store.distanceKm,
        partnerId: store.partnerId,
        ratingAverage: store.ratingAverage,
        ratingCount: store.ratingCount,
        stores: [store],
      );
      continue;
    }
    // The rating belongs to the partner, so its first store that has it speaks
    // for all of them. Stores of two different partners can still meet on one
    // card (matched by name): such a card names no partner and shows no
    // rating, rather than the rating of the wrong one.
    if (store.partnerId != null &&
        earlier.partnerId != null &&
        store.partnerId != earlier.partnerId) {
      mixed.add(partner.id);
    }
    final ambiguous = mixed.contains(partner.id);
    final kept = earlier.partnerId != null;
    final distances = [?earlier.distanceKm, ?store.distanceKm];
    entries[partner.id] = DirectoryEntry(
      partner: partner,
      tier: earlier.tier ?? store.tier,
      distanceKm: distances.isEmpty
          ? null
          : distances.reduce((a, b) => a < b ? a : b),
      partnerId: ambiguous
          ? null
          : (kept ? earlier.partnerId : store.partnerId),
      ratingAverage: ambiguous
          ? null
          : (kept ? earlier.ratingAverage : store.ratingAverage),
      ratingCount: ambiguous
          ? 0
          : (kept ? earlier.ratingCount : store.ratingCount),
      stores: [...earlier.stores, store],
    );
  }
  return entries.values.toList(growable: false);
}

/// The store's own logo and links win over the old catalog's whenever the server has them.
PartnerSummary _withStoreFields(PartnerSummary partner, DirectoryStore store) {
  final logo = store.logoUrl?.trim() ?? '';
  if (logo.isEmpty && store.instagramUrl.isEmpty && store.facebookUrl.isEmpty && store.websiteUrl.isEmpty) {
    return partner;
  }
  return partner.copyWith(
    imageUrl: logo.isEmpty ? null : logo,
    instagramUrl: store.instagramUrl.isEmpty ? null : store.instagramUrl,
    facebookUrl: store.facebookUrl.isEmpty ? null : store.facebookUrl,
    websiteUrl: store.websiteUrl.isEmpty ? null : store.websiteUrl,
  );
}

String _nameKey(String name) => name.trim().toLowerCase();

PartnerSummary _fromStore(DirectoryStore store) => PartnerSummary(
  id: store.id,
  slug: '',
  name: store.name,
  category: store.category,
  discount: store.discountPercent,
  defaultDiscount: store.discountPercent,
  imageUrl: store.logoUrl ?? '',
  instagramUrl: store.instagramUrl,
  facebookUrl: store.facebookUrl,
  websiteUrl: store.websiteUrl,
  description: store.description,
  location: [
    store.cityName,
    store.addressName,
  ].where((part) => part.trim().isNotEmpty).join(' — '),
  featured: store.tier != null,
  phone: store.contactPhone,
  branches: [
    PartnerBranch(
      id: store.id,
      name: store.name,
      city: store.cityName,
      address: store.addressName,
      latitude: store.latitude,
      longitude: store.longitude,
    ),
  ],
);
