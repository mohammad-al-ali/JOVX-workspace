/// The Damascus calendar day (UTC midnight) an instant falls on. The app reads
/// the server's Damascus days as UTC+03:00, like the rest of its date code.
DateTime damascusDay(DateTime instant) {
  final local = instant.toUtc().add(const Duration(hours: 3));
  return DateTime.utc(local.year, local.month, local.day);
}

/// A product of the points store as the server lists it: published, with a
/// piece left. The server decides what is listed; the app filters nothing.
final class PointsStoreProduct {
  const PointsStoreProduct({
    required this.id,
    required this.name,
    required this.pointsPrice,
    required this.pickupPlace,
    required this.pickupMonths,
    this.description,
    this.imageUrl = '',
  });

  final String id;
  final String name;
  final String? description;

  /// A ready-to-load address, or empty when the product has no picture yet
  /// (the screen paints a placeholder).
  final String imageUrl;
  final int pointsPrice;
  final String pickupPlace;
  final int pickupMonths;
}

/// One page of products. [hasMore] is true when the server has rows past it.
final class PointsStoreProductPage {
  const PointsStoreProductPage({required this.items, required this.hasMore});

  final List<PointsStoreProduct> items;
  final bool hasMore;
}

enum RewardReservationStatus { ready, delivered, expired, cancelled, unknown }

/// The member's reservation. Name, points, place and dates were frozen by the
/// server when it was made.
final class RewardReservation {
  const RewardReservation({
    required this.id,
    required this.status,
    required this.productId,
    required this.productName,
    required this.pointsPaid,
    required this.pickupPlace,
    required this.reservedAt,
    required this.lastDay,
    required this.expiresAt,
    this.imageUrl = '',
    this.deliveredAt,
    this.expiredAt,
    this.cancelledAt,
    this.cancelReason,
  });

  final String id;
  final RewardReservationStatus status;
  final String productId;
  final String productName;
  final String imageUrl;
  final int pointsPaid;
  final String pickupPlace;
  final DateTime reservedAt;

  /// The last Damascus day to collect, as the server's calendar date (UTC midnight).
  final DateTime lastDay;
  final DateTime expiresAt;
  final DateTime? deliveredAt;
  final DateTime? expiredAt;
  final DateTime? cancelledAt;

  /// Why administration cancelled it; null for every other state.
  final String? cancelReason;
}

final class RewardReservationPage {
  const RewardReservationPage({required this.items, required this.hasMore});

  final List<RewardReservation> items;
  final bool hasMore;
}

/// Points store data. Failures are `JovxApiException`s carrying the server's code.
abstract interface class PointsStoreRepository {
  /// Products the server lists, newest first, from [offset].
  Future<PointsStoreProductPage> products({int offset = 0, int limit = 20});

  /// Reserves one piece. [requestId] stays the same across a retry of the same
  /// attempt, so a lost answer never reserves twice.
  Future<RewardReservation> reserve({required String requestId, required String productId});

  /// The card holder's reservations, newest first, in every state.
  Future<RewardReservationPage> myReservations({int offset = 0, int limit = 20});
}
