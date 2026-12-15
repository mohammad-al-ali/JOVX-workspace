/// One partner product as the Home discounts and the Store show it. The server
/// decides which products appear and in what order; the app does not re-sort
/// them.
class HomeOffer {
  final String id;
  final String name;
  final String storeName;

  /// The store that sells it on the Spring API; empty when the source does not
  /// say. Without it the product cannot lead to its store.
  final String storeId;

  /// The store's city, when the source sends it (the Home discounts do not).
  final String cityName;
  final String categoryId;
  final String categoryName;

  /// Whole pounds, before and after the member discount.
  final int price, memberPrice;
  final int discountPercent;
  final int points;

  /// The first picture; empty when the product has no picture.
  final String imageUrl;

  /// Every picture, in the server's order ([imageUrl] is the first). Empty
  /// when the product has none.
  final List<String> imageUrls;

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
    this.storeId = '',
    this.cityName = '',
    this.categoryId = '',
    this.categoryName = '',
    this.points = 0,
    this.imageUrl = '',
    this.imageUrls = const [],
    this.description = '',
    this.featured = false,
    this.outOfStock = false,
    this.favorite = false,
  });

  /// The pictures to show: [imageUrls], or the single [imageUrl] when a source
  /// gave only that one; empty when the product has none.
  List<String> get pictures => imageUrls.isNotEmpty
      ? imageUrls
      : (imageUrl.isEmpty ? const [] : [imageUrl]);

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
