import 'partner_home_repository.dart';

/// Selling at the counter, on the server's rules: the seller scans the member, builds the
/// invoice, and the server prices it, takes the points from the partner's wallet and
/// gives them to the member in one transaction.
abstract interface class PartnerSalesRepository {
  /// What this account may do and in which stores.
  Future<PartnerSellContext> context();

  /// Reads the member's QR or card code. The scan is held for a few minutes.
  Future<PartnerMemberScan> scan({required String storeId, required String code});

  /// The store's approved, shown products at the member price.
  Future<List<PartnerSellableProduct>> products(String storeId);

  /// Sells one invoice: store products ([quantities] by product id, and [terms] where the
  /// seller changed them), free lines, or both.
  /// [requestId] is created once per invoice: sending the same one again returns the first
  /// sale instead of selling twice.
  Future<PartnerSaleItem> sellInvoice({
    required String requestId,
    required String scanId,
    required Map<String, int> quantities,
    Map<String, PartnerProductTerms> terms = const {},
    List<PartnerFreeLine> freeLines = const [],
  });

  /// The receipt of one sale.
  Future<PartnerSaleItem> receipt(String saleId);

  /// Asks the member to accept the cancellation of a sale.
  Future<PartnerSaleItem> requestCancellation(String saleId, {String? reason});
}

final class PartnerSellStore {
  const PartnerSellStore({required this.id, required this.name, required this.active});
  final String id;
  final String name;
  final bool active;
}

final class PartnerSellContext {
  const PartnerSellContext({
    required this.partnerName,
    required this.partnerActive,
    required this.minimumDiscountPercent,
    required this.stores,
    required this.canScan,
    required this.canSellProducts,
    required this.canSellFree,
    this.pointsPercent,
  });
  final String partnerName;
  final bool partnerActive;
  final num minimumDiscountPercent;
  final List<PartnerSellStore> stores;
  final bool canScan;
  final bool canSellProducts;
  final bool canSellFree;

  /// The points agreed with the partner, as a percent of the price before discount. Null
  /// from a server that does not say.
  final num? pointsPercent;

  List<PartnerSellStore> get activeStores => [
    for (final s in stores)
      if (s.active) s,
  ];
}

final class PartnerMemberScan {
  const PartnerMemberScan({
    required this.scanId,
    required this.storeId,
    required this.expiresAt,
    required this.memberName,
    required this.memberNumber,
    required this.maskedCard,
    required this.minimumDiscountPercent,
    this.cart = const [],
  });
  final String scanId;
  final String storeId;
  final DateTime expiresAt;
  final String memberName;
  final String memberNumber;
  final String maskedCard;
  final num minimumDiscountPercent;

  /// What the buyer asked for from this store; nothing is reserved.
  final List<PartnerCartLine> cart;
}

final class PartnerCartLine {
  const PartnerCartLine({required this.productId, required this.name, required this.quantity, required this.available});
  final String productId;
  final String name;
  final int quantity;

  /// False for a product that is no longer offered: it cannot be sold.
  final bool available;
}

/// A service, or a product the store does not list. A null [discountPercent] or [points]
/// means what the partner agreed with the administration, as the server counts it.
final class PartnerFreeLine {
  const PartnerFreeLine({required this.name, required this.gross, this.discountPercent, this.points});
  final String name;
  final int gross;
  final num? discountPercent;
  final int? points;
}

/// What the seller gives this buyer on one piece of a product, instead of its own price and
/// points. The server takes a lower price or more points, never less for the member.
final class PartnerProductTerms {
  const PartnerProductTerms({required this.memberPrice, required this.points});
  final int memberPrice;
  final int points;
}

final class PartnerSellableProduct {
  const PartnerSellableProduct({
    required this.id,
    required this.name,
    required this.price,
    required this.memberPrice,
    required this.points,
    required this.stock,
    required this.outOfStock,
    this.imageUrl,
  });
  final String id;
  final String name;
  final int price;
  final int memberPrice;
  final int points;

  /// Null when the product is not stock-tracked.
  final int? stock;
  final bool outOfStock;

  /// The cover picture; null when the product has none.
  final String? imageUrl;
}
