// The points store as administration manages it (owner decisions
// 2026-12-19). The server owns every rule: prices, stock, deadlines, who may
// cancel or hand over. These types only carry what the server answers.

enum RewardVisibility { published, hidden }

enum ReservationStatus { ready, delivered, expired, cancelled, unknown }

/// A product of the points store.
class RewardProduct {
  final String id;
  final String name;
  final String? description;

  /// Absolute address of the picture; null until one is uploaded.
  final String? imageUrl;
  final int pointsPrice;

  /// Pieces still available to reserve.
  final int stock;
  final String pickupPlace;
  final int pickupMonths;
  final RewardVisibility visibility;

  /// Members can see it now: published and with a piece left.
  final bool shown;

  const RewardProduct({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.pointsPrice,
    required this.stock,
    required this.pickupPlace,
    required this.pickupMonths,
    required this.visibility,
    required this.shown,
  });

  bool get published => visibility == RewardVisibility.published;
  bool get soldOut => stock <= 0;
}

/// The fields of a product the administration types. [stock] is the final
/// number; [expectedStock] (edits only) is the stock the screen showed.
class RewardProductDraft {
  final String name;
  final String? description;
  final int pointsPrice;
  final int stock;
  final String pickupPlace;
  final int pickupMonths;

  const RewardProductDraft({
    required this.name,
    this.description,
    required this.pointsPrice,
    required this.stock,
    required this.pickupPlace,
    required this.pickupMonths,
  });
}

/// A reservation as administration sees it.
class RewardReservation {
  final String id;
  final ReservationStatus status;
  final String productName;
  final int pointsPaid;
  final String pickupPlace;
  final DateTime reservedAt;

  /// The last Damascus day to collect, as `YYYY-MM-DD`.
  final String lastDay;
  final String? memberName;
  final String? memberNumber;
  final DateTime? deliveredAt;
  final String? deliveredByName;
  final DateTime? expiredAt;
  final DateTime? cancelledAt;
  final String? cancelledByName;
  final String? cancelReason;

  const RewardReservation({
    required this.id,
    required this.status,
    required this.productName,
    required this.pointsPaid,
    required this.pickupPlace,
    required this.reservedAt,
    required this.lastDay,
    this.memberName,
    this.memberNumber,
    this.deliveredAt,
    this.deliveredByName,
    this.expiredAt,
    this.cancelledAt,
    this.cancelledByName,
    this.cancelReason,
  });

  bool get ready => status == ReservationStatus.ready;
}

/// One page of a list, in the server's order.
class PointsStorePage<T> {
  final List<T> items;
  final int total;

  const PointsStorePage({required this.items, required this.total});
}

/// The member a scan identified.
class ScannedMember {
  final String name;
  final String? memberNumber;
  final String maskedCard;

  const ScannedMember({
    required this.name,
    this.memberNumber,
    required this.maskedCard,
  });
}

/// A READY reservation the scanned member can collect now.
class PickupReservation {
  final String id;
  final String productName;
  final int pointsPaid;
  final String pickupPlace;
  final String lastDay;

  const PickupReservation({
    required this.id,
    required this.productName,
    required this.pointsPaid,
    required this.pickupPlace,
    required this.lastDay,
  });
}

/// A scan, good until [expiresAt] (5 minutes); each delivery carries [id].
class PickupScan {
  final String id;
  final DateTime expiresAt;
  final ScannedMember member;
  final List<PickupReservation> reservations;

  const PickupScan({
    required this.id,
    required this.expiresAt,
    required this.member,
    required this.reservations,
  });
}

/// Why the server refused a request, in its terms.
enum PointsStoreFailure {
  stockChanged,
  productNotFound,
  invalidName,
  invalidDescription,
  invalidPrice,
  invalidStock,
  invalidPickupPlace,
  invalidPickupMonths,
  imageTooLarge,
  imageType,
  imageBusy,
  imageStorage,
  invalidCancelReason,
  reservationNotFound,
  alreadyDelivered,
  reservationExpired,
  reservationCancelled,
  deadlinePassed,
  familyCodeNotAllowed,
  scanInvalid,
  scanNotFound,
  scanExpired,
  membershipExpired,
  cardNotActive,
  invalidQuery,

  /// Bean validation refused the request before any rule (a field out of range).
  invalidRequest,
  forbidden,
  network,
  unknown,

  /// Not a refusal: a second action arrived while one was on its way, so
  /// nothing was sent.
  ignored,
}

final class PointsStoreException implements Exception {
  final PointsStoreFailure reason;
  const PointsStoreException(this.reason);
}

abstract interface class PointsStoreRepository {
  /// Newest first; hidden and sold-out products included. The server applies
  /// the name [search] and the [visibility] filter.
  Future<PointsStorePage<RewardProduct>> products({
    String search = '',
    RewardVisibility? visibility,
    int offset = 0,
  });

  /// A new product. Retrying with the same [requestId] returns the product
  /// already created.
  Future<RewardProduct> createProduct(
    RewardProductDraft draft, {
    required bool published,
    required String requestId,
  });

  Future<RewardProduct> product(String id);

  /// Saves every field but the picture and the visibility. [expectedStock] is
  /// the stock the screen showed; a different stock on the server refuses the
  /// save with [PointsStoreFailure.stockChanged].
  Future<RewardProduct> updateProduct(
    String id,
    RewardProductDraft draft, {
    required int expectedStock,
  });

  /// Uploads the picture at [filePath] (JPEG or PNG, up to 2 MB).
  Future<RewardProduct> uploadImage(String id, String filePath);

  Future<RewardProduct> setPublished(String id, bool published);

  /// Newest first. [status] null means every status; [search] is part of a
  /// member's name or at least 3 digits of the phone.
  Future<PointsStorePage<RewardReservation>> reservations({
    ReservationStatus? status,
    String? search,
    int offset = 0,
  });

  /// Cancels a READY reservation; the member reads [reason].
  Future<RewardReservation> cancel(String reservationId, String reason);

  /// Identifies the member from the scanned [code].
  Future<PickupScan> scan(String code);

  /// Closes one READY reservation of the scan as delivered.
  Future<RewardReservation> deliver(String scanId, String reservationId);
}
