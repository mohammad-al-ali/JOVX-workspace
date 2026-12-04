import '../../catalog/data/catalog_repository.dart';

/// A partner's paid tier, as the server reports it. Regular partners have none.
enum PartnerTier {
  gold,
  silver,
  bronze;

  static PartnerTier? parse(String? raw) =>
      switch (raw?.trim().toUpperCase()) {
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
  final String contactPhone;
  final String description;
  final String? logoUrl;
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
    this.contactPhone = '',
    this.description = '',
    this.logoUrl,
    this.latitude,
    this.longitude,
    this.distanceMeters,
    this.partnerId,
    this.ratingAverage,
    this.ratingCount = 0,
  });

  double? get distanceKm =>
      distanceMeters == null ? null : distanceMeters! / 1000;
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

abstract interface class PartnerDirectoryRepository {
  /// The longest search text the server accepts.
  static const maxQueryLength = 100;

  /// One page of stores in the server's own order: gold, silver, bronze, then
  /// regular, with the daily turns inside each tier. With [query], only the
  /// stores the server matches: by store name, category or product name.
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    String? query,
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

  const DirectoryEntry({
    required this.partner,
    required this.tier,
    required this.distanceKm,
    this.partnerId,
    this.ratingAverage,
    this.ratingCount = 0,
  });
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
    final partner =
        byBranch[store.id] ??
        byId[store.id] ??
        byName[_nameKey(store.name)] ??
        _fromStore(store);
    final earlier = entries[partner.id];
    if (earlier == null) {
      entries[partner.id] = DirectoryEntry(
        partner: partner,
        tier: store.tier,
        distanceKm: store.distanceKm,
        partnerId: store.partnerId,
        ratingAverage: store.ratingAverage,
        ratingCount: store.ratingCount,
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
    );
  }
  return entries.values.toList(growable: false);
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
