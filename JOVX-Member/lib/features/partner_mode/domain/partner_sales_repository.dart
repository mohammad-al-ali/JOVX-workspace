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

  /// Sells products. [requestId] is created once per invoice: sending the same one again
  /// returns the first sale instead of selling twice.
  Future<PartnerSaleItem> sellProducts({
    required String requestId,
    required String scanId,
    required Map<String, int> quantities,
  });

  /// A sale without products. A null [discountPercent] or [points] means the server's
  /// minimum.
  Future<PartnerSaleItem> sellFree({
    required String requestId,
    required String scanId,
    required int gross,
    num? discountPercent,
    int? points,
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
  });
  final String partnerName;
  final bool partnerActive;
  final num minimumDiscountPercent;
  final List<PartnerSellStore> stores;
  final bool canScan;
  final bool canSellProducts;
  final bool canSellFree;

  List<PartnerSellStore> get activeStores => [for (final s in stores) if (s.active) s];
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
  });
  final String scanId;
  final String storeId;
  final DateTime expiresAt;
  final String memberName;
  final String memberNumber;
  final String maskedCard;
  final num minimumDiscountPercent;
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
  });
  final String id;
  final String name;
  final int price;
  final int memberPrice;
  final int points;

  /// Null when the product is not stock-tracked.
  final int? stock;
  final bool outOfStock;
}
