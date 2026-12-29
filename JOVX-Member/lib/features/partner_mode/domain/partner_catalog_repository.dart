/// The partner's products on the Spring API. Prices, the member price, the minimum
/// points, the review state and what members see are all the server's; the app shows
/// its answers and sends what the partner typed.
abstract interface class PartnerCatalogRepository {
  /// The store whose products the account manages (one store per partner for now);
  /// null when the account has none.
  Future<PartnerCatalogStore?> store();

  Future<List<PartnerCatalogCategory>> categories();

  Future<List<PartnerProduct>> products(String storeId);

  /// [requestId] is made once per form, so a repeated send returns the first product.
  Future<PartnerProduct> create(String storeId, String requestId, PartnerProductDraft draft);

  /// [expectedVersion] guards against overwriting a newer edit.
  Future<PartnerProduct> update(String productId, int expectedVersion, PartnerProductDraft draft);

  Future<PartnerProduct> setStock(String productId, int stock);

  Future<PartnerProduct> setPublished(String productId, bool published);

  Future<void> delete(String productId);

  /// [filePath] is a prepared JPEG or PNG on the phone.
  Future<PartnerProduct> addImage(String productId, String filePath);

  Future<PartnerProduct> removeImage(String productId, String imageId);

  /// What the server would give for a price (and the optional member price and points), without
  /// saving anything: the preview in the form shows it, the app never computes it.
  Future<PartnerProductQuote> quote({required int price, int? memberPrice, int? points});
}

/// The server's answer for a price: what a member would pay and earn.
class PartnerProductQuote {
  const PartnerProductQuote({
    required this.memberPrice,
    required this.discountPercent,
    required this.minimumPoints,
    required this.points,
    this.memberPoints,
  });

  final int memberPrice;
  final int discountPercent;
  final int minimumPoints;
  final int points;

  /// What a member would really earn at the partner's tier; null when the server did not say.
  final int? memberPoints;
}

final class PartnerCatalogStore {
  const PartnerCatalogStore(this.id, this.name);
  final String id;
  final String name;
}

final class PartnerCatalogCategory {
  const PartnerCatalogCategory(this.id, this.name);
  final String id;
  final String name;
}

enum PartnerReviewStatus {
  pending,
  approved,
  rejected,
  hidden;

  /// Administration said no: its reason still applies. Any other status has only an old one.
  bool get refused => this == rejected || this == hidden;
}

final class PartnerProductImage {
  const PartnerProductImage({required this.id, required this.position, required this.url});
  final String id;
  final int position;

  /// Absolute, ready for the image widget.
  final String url;
}

final class PartnerProduct {
  const PartnerProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.price,
    required this.memberPrice,
    required this.customMemberPrice,
    required this.points,
    required this.memberPoints,
    required this.minimumPoints,
    required this.stockTracked,
    required this.stock,
    required this.review,
    required this.reviewReason,
    required this.published,
    required this.visibleToMembers,
    required this.version,
    required this.images,
  });

  final String id;
  final String name;
  final String description;
  final String categoryId;
  final String categoryName;
  final int price;

  /// What a member pays: the custom price, or the server's automatic one.
  final int memberPrice;
  final bool customMemberPrice;
  /// The points the partner set (at least [minimumPoints]).
  final int points;

  /// What a member really earns and the partner's wallet pays: the server raises [points] by the partner's tier.
  final int memberPoints;
  final int minimumPoints;
  final bool stockTracked;
  final int? stock;
  final PartnerReviewStatus review;
  final String reviewReason;

  /// The partner's own show / hide switch.
  final bool published;
  final bool visibleToMembers;
  final int version;
  final List<PartnerProductImage> images;

  bool get outOfStock => stockTracked && (stock ?? 0) <= 0;
}

/// What the form sends. A null [memberPrice] asks for the automatic price and a null
/// [points] for the minimum; the server computes both.
final class PartnerProductDraft {
  const PartnerProductDraft({
    required this.name,
    required this.categoryId,
    required this.price,
    this.description = '',
    this.memberPrice,
    this.points,
    this.stockTracked = false,
    this.stock,
  });

  final String name;
  final String categoryId;
  final int price;
  final String description;
  final int? memberPrice;
  final int? points;
  final bool stockTracked;
  final int? stock;
}
