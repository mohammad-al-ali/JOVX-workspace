/// One partner product as the Home discounts and the Store show it. The server
/// decides which products appear and in what order; the app does not re-sort
/// them.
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

  /// Sold out for now; the discounts never list such a product.
  final bool outOfStock;

  /// Marked as a favourite by the signed-in account. False when the list does
  /// not tell: a guest's Store, the Home discounts.
  final bool favorite;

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
    this.outOfStock = false,
    this.favorite = false,
  });

  int get saving => price > memberPrice ? price - memberPrice : 0;
}

/// A page of the full discounts list, or of the Store's products.
class HomeOfferPage {
  final List<HomeOffer> offers;

  /// Where the next page starts; null when there is nothing more to ask for.
  final int? nextOffset;

  /// How many products the whole list has, when the server said.
  final int? total;

  const HomeOfferPage(this.offers, {this.nextOffset, this.total});
}
