/// What the partner's home shows, read from the server in independent parts so one
/// failing part never hides the others.
abstract interface class PartnerHomeRepository {
  /// Who is signed in: the partner, its first active store and the account's role.
  Future<PartnerHomeHeader> header();

  /// The wallet balance, or null when the account may not read the wallet (an
  /// employee without that right).
  Future<PartnerWalletBalance?> wallet();

  /// The figures, daily bars and best sellers of [days] (1, 7 or 30), Damascus time.
  Future<PartnerSalesSummary> summary({required int days});

  /// One page of sales with their lines, newest first; [days] and [status] narrow the list.
  Future<List<PartnerSaleItem>> sales({required int offset, required int limit, int? days, PartnerSaleStatus? status});
}

enum PartnerSaleStatus { completed, cancelled }

/// The completed sales of one Damascus day.
final class PartnerDailySales {
  const PartnerDailySales({required this.day, required this.sales, required this.net});
  final DateTime day;
  final int sales;
  final int net;
}

final class PartnerTopProduct {
  const PartnerTopProduct({required this.name, required this.quantity, required this.net});
  final String name;
  final int quantity;
  final int net;
}

final class PartnerHomeHeader {
  const PartnerHomeHeader({required this.partnerName, required this.storeName, required this.owner});
  final String partnerName;
  final String storeName;
  final bool owner;
}

final class PartnerWalletBalance {
  const PartnerWalletBalance({required this.balance, required this.lowBalanceThreshold});
  final int balance;
  final int lowBalanceThreshold;

  bool get low => lowBalanceThreshold > 0 && balance < lowBalanceThreshold;
}

final class PartnerSalesSummary {
  const PartnerSalesSummary({
    required this.days,
    required this.sales,
    required this.customers,
    required this.gross,
    required this.discount,
    required this.net,
    required this.points,
    this.daily = const <PartnerDailySales>[],
    this.topProducts = const <PartnerTopProduct>[],
  });
  final int days;
  final int sales;
  final int customers;
  final int gross;
  final int discount;
  final int net;
  final int points;

  /// Oldest first, one per day of the period; empty when the server does not send it.
  final List<PartnerDailySales> daily;
  final List<PartnerTopProduct> topProducts;
}

/// A sold line that asked for more than the stock the partner had counted. The sale went through
/// (owner decision 2026-12-21) and the stock stays at zero; the partner is told to correct it.
final class PartnerStockWarning {
  const PartnerStockWarning({required this.name, required this.requested, required this.available});
  final String name;
  final int requested;
  final int available;
}

final class PartnerSaleItem {
  const PartnerSaleItem({
    required this.id,
    required this.memberName,
    required this.storeName,
    required this.net,
    required this.points,
    required this.cancelled,
    required this.createdAt,
    this.gross = 0,
    this.discount = 0,
    this.discountPercent,
    this.sellerName = '',
    this.memberNumber = '',
    this.lines = const <PartnerSaleLine>[],
    this.free = false,
    this.cancellation = PartnerCancellationState.none,
    this.stockWarnings = const <PartnerStockWarning>[],
  });
  final String id;
  final String memberName;
  final String storeName;
  final int net;
  final int points;
  final bool cancelled;
  final DateTime? createdAt;
  final int gross;
  final int discount;
  final num? discountPercent;
  final String sellerName;
  final String memberNumber;
  final List<PartnerStockWarning> stockWarnings;
  final List<PartnerSaleLine> lines;
  final bool free;
  final PartnerCancellationState cancellation;
}

/// Where the member's decision on a cancellation request stands.
enum PartnerCancellationState { none, pending, accepted, rejected, expired }

final class PartnerSaleLine {
  const PartnerSaleLine({required this.name, required this.quantity, required this.net, required this.points});
  final String name;
  final int quantity;
  final int net;
  final int points;
}
