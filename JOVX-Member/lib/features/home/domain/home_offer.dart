/// One discounted product as the Home discounts show it. The server decides
/// which offers appear and in what order; the app does not re-sort them.
class HomeOffer {
  final String id;
  final String name;
  final String storeName;
  final String categoryId;
  final String categoryName;

  /// Whole pounds, before and after the member discount.
  final int price, memberPrice;
  final int discountPercent;
  final int points;

  /// Empty when the product has no picture.
  final String imageUrl;

  /// Description, when the source sends one.
  final String description;
  final bool featured;

  const HomeOffer({
    required this.id,
    required this.name,
    required this.storeName,
    required this.price,
    required this.memberPrice,
    required this.discountPercent,
    this.categoryId = '',
    this.categoryName = '',
    this.points = 0,
    this.imageUrl = '',
    this.description = '',
    this.featured = false,
  });

  int get saving => price > memberPrice ? price - memberPrice : 0;
}

/// A page of the full discounts list.
class HomeOfferPage {
  final List<HomeOffer> offers;

  /// Where the next page starts; null when there is nothing more to ask for.
  final int? nextOffset;

  const HomeOfferPage(this.offers, {this.nextOffset});
}
