/// The server's review states of a partner product.
enum ProductReviewStatus { pending, approved, rejected, hidden }

/// One partner product as the server shows it to administration. Amounts are whole units of [currency].
class ReviewProduct {
  const ReviewProduct({
    required this.id,
    required this.name,
    this.storeName = '',
    this.categoryName = '',
    this.description = '',
    this.priceAmount = 0,
    this.memberPriceAmount = 0,
    this.customMemberPrice = false,
    this.currency = 'SYP',
    this.points = 0,
    this.memberPoints = 0,
    this.stockTracked = false,
    this.stock,
    this.status,
    this.reviewReason = '',
    this.published = true,
    this.visibleToMembers = false,
    this.imageUrls = const [],
    this.updatedAt,
  });

  final String id;
  final String name;
  final String storeName;
  final String categoryName;
  final String description;
  final int priceAmount;

  /// The member price in force; [customMemberPrice] says the partner chose it.
  final int memberPriceAmount;
  final bool customMemberPrice;
  final String currency;

  /// The product's points, and what a member earns with the partner's tier.
  final int points;
  final int memberPoints;

  final bool stockTracked;
  final int? stock;

  /// Null when the server sends a state this version does not know.
  final ProductReviewStatus? status;

  /// Why it was refused or hidden; empty when the server sends none.
  final String reviewReason;

  /// The partner's own show/hide switch.
  final bool published;
  final bool visibleToMembers;

  /// Absolute addresses, in the server's order.
  final List<String> imageUrls;
  final DateTime? updatedAt;
}

/// Why reading or deciding failed, in the server's terms.
enum ProductReviewFailure {
  notPending,
  notApproved,
  notFound,
  reasonRequired,
  invalidReason,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class ProductReviewException implements Exception {
  const ProductReviewException(this.reason);
  final ProductReviewFailure reason;
}

/// The longest refusal or hiding reason the server accepts.
const productReviewReasonMax = 500;

abstract interface class ProductReviewRepository {
  /// The products in [status], the longest untouched first.
  Future<List<ReviewProduct>> list(ProductReviewStatus status);

  Future<void> approve(String productId);

  /// Refuses the product with [reason]; the partner is told.
  Future<void> reject(String productId, String reason);

  /// Takes the product off the members' view with [reason]; the partner is told.
  Future<void> hide(String productId, String reason);
}
