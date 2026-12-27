/// The ad places of the member app (owner decisions 2026-12-04). The server
/// decides which ads a place shows and when; an empty answer hides the place.
enum AdSlot {
  homeTop('HOME_TOP'),
  partnersList('PARTNERS_LIST'),
  storeTop('STORE_TOP'),

  /// The points page and the points store.
  pointsTop('POINTS_TOP');

  final String wire;
  const AdSlot(this.wire);
}

enum AdDestination { partner, product, none }

enum AdEventKind { view, click }

/// One ad as the app shows it.
class SponsoredAd {
  final String id;
  final AdSlot slot;
  final String title;
  final String subtitle;
  final String imageUrl;
  final AdDestination destination;

  /// The product for [AdDestination.product]; for a partner, its store.
  final String destinationId;

  /// The store page to open for a partner or a product's store.
  final String storeId;

  const SponsoredAd({
    required this.id,
    required this.slot,
    required this.title,
    required this.imageUrl,
    this.subtitle = '',
    this.destination = AdDestination.none,
    this.destinationId = '',
    this.storeId = '',
  });
}

abstract interface class SponsoredAdsRepository {
  /// The ads of [slot] in display order; empty when the place is off, has
  /// nothing in force, or the server cannot be reached.
  Future<List<SponsoredAd>> ads(AdSlot slot);

  /// Counts a view or a click. Best effort: never throws.
  Future<void> record(SponsoredAd ad, AdEventKind kind);
}
