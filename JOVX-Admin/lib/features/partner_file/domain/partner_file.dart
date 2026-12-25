import '../../partners_list/domain/partners_list.dart';

/// One store of a partner, as its file shows it.
class PartnerStore {
  final String id;
  final String name;
  final String category;
  final String city;
  final String area;
  final String addressDetails;

  /// The server's word for the store's state (`ACTIVE`, `SUSPENDED`, `PENDING`).
  final String status;

  /// Whether members can see its distance and find it on the map.
  final bool hasLocation;

  const PartnerStore({
    required this.id,
    required this.name,
    this.category = '',
    this.city = '',
    this.area = '',
    this.addressDetails = '',
    this.status = '',
    this.hasLocation = false,
  });
}

/// Everything administration sees about one partner (`GET /admin/partners/{id}`).
class PartnerFile {
  final String id;

  /// The first store's name, else the owner's.
  final String name;
  final String ownerName;
  final String phone;
  final PartnerStatus status;

  /// Why it is suspended or terminated; empty otherwise.
  final String statusReason;
  final DateTime? statusChangedAt;
  final num? discountPercent;

  /// `GOLD`, `SILVER`, `BRONZE` or `REGULAR`, as the server sends it.
  final String tier;
  final DateTime? tierExpiresOn;
  final int? pointsPercent;

  /// The WhatsApp number of the partner (E.164), null while none is set.
  final String? contactPhone;
  final List<PartnerStore> stores;

  const PartnerFile({
    required this.id,
    required this.name,
    required this.status,
    this.ownerName = '',
    this.phone = '',
    this.statusReason = '',
    this.statusChangedAt,
    this.discountPercent,
    this.tier = '',
    this.tierExpiresOn,
    this.pointsPercent,
    this.contactPhone,
    this.stores = const [],
  });
}

/// One employee of a partner. Administration only reads the list and may
/// stop an account or lift its own stop.
class PartnerEmployee {
  final String id;
  final String name;
  final String phone;
  final bool active;
  final bool suspendedByAdministration;
  final String administrationReason;
  final int storeCount;

  const PartnerEmployee({
    required this.id,
    required this.name,
    this.phone = '',
    this.active = true,
    this.suspendedByAdministration = false,
    this.administrationReason = '',
    this.storeCount = 0,
  });
}

/// Why the file could not be read or an action was refused, in the server's terms.
enum PartnerFileFailure {
  notFound,
  terminated,
  notActivated,
  notPending,
  reasonRequired,
  weakPin,
  invalidDiscount,
  invalidRequest,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class PartnerFileException implements Exception {
  final PartnerFileFailure reason;
  const PartnerFileException(this.reason);
}

/// Reads one partner and changes what administration may change. The server
/// owns every rule: who may act, which states allow what.
abstract interface class PartnerFileRepository {
  Future<PartnerFile> load(String partnerId);

  Future<List<PartnerEmployee>> employees(String partnerId);

  /// Activates a partner that still waits (PENDING).
  Future<void> activate(String partnerId);

  /// Stops the partner; the server requires [reason].
  Future<void> suspend(String partnerId, String reason);

  /// Lifts a suspension.
  Future<void> reactivate(String partnerId);

  /// Ends the partnership for good; the server requires [reason].
  Future<void> terminate(String partnerId, String reason);

  Future<void> setDiscount(String partnerId, num percent);

  /// Replaces the owner's PIN and ends every session of the partner.
  Future<void> resetPin(String partnerId, String pin);

  /// Stops one employee's account ([reason] required), or lifts that stop.
  Future<void> setEmployeeSuspended(
    String partnerId,
    String employeeId, {
    required bool suspended,
    String reason = '',
  });
}
