/// The opening hours of one weekday (ISO: 1 = Monday ... 7 = Sunday).
/// Times are `HH:mm`, null on a closed day. A closing time before the opening
/// one means after midnight: the server reads it that way.
class StoreDay {
  final int weekday;
  final bool closed;
  final String? opensAt;
  final String? closesAt;

  const StoreDay(this.weekday, {this.closed = false, this.opensAt, this.closesAt});

  const StoreDay.closed(this.weekday) : closed = true, opensAt = null, closesAt = null;

  /// The server refuses a day that opens and closes at the same minute.
  bool get valid => closed || (opensAt != null && closesAt != null && opensAt != closesAt);

  bool get pastMidnight =>
      !closed && opensAt != null && closesAt != null && closesAt!.compareTo(opensAt!) < 0;

  StoreDay withTimes(String opens, String closes) =>
      StoreDay(weekday, opensAt: opens, closesAt: closes);
}

/// One store as administration manages it (`GET /admin/partners/{id}`).
class ManagedStore {
  final String id;
  final String name;
  final String categoryId;
  final String categoryName;
  final String cityId;
  final String cityName;
  final String addressId;
  final String addressName;
  final String addressDetails;

  /// The store's own phone, shown to members; not the partner's login phone.
  final String contactPhone;
  final String description;
  final num? latitude;
  final num? longitude;
  final String instagramUrl;
  final String facebookUrl;
  final String websiteUrl;

  /// The server's word: `ACTIVE`, `SUSPENDED` or `PENDING`.
  final String status;

  /// Empty while no hours were ever set; else the seven days.
  final List<StoreDay> hours;

  const ManagedStore({
    required this.id,
    required this.name,
    this.categoryId = '',
    this.categoryName = '',
    this.cityId = '',
    this.cityName = '',
    this.addressId = '',
    this.addressName = '',
    this.addressDetails = '',
    this.contactPhone = '',
    this.description = '',
    this.latitude,
    this.longitude,
    this.instagramUrl = '',
    this.facebookUrl = '',
    this.websiteUrl = '',
    this.status = '',
    this.hours = const [],
  });

  bool get active => status == 'ACTIVE';
  bool get suspended => status == 'SUSPENDED';
  bool get hasLocation => latitude != null && longitude != null;
}

/// What the edit form sends. The map point and the logo are not part of it:
/// they have their own screens and are kept as they are.
class StoreEdit {
  final String name;
  final String categoryId;
  final String cityId;
  final String addressId;
  final String addressDetails;
  final String contactPhone;
  final String description;
  final String instagramUrl;
  final String facebookUrl;
  final String websiteUrl;

  const StoreEdit({
    required this.name,
    required this.categoryId,
    required this.cityId,
    required this.addressId,
    this.addressDetails = '',
    this.contactPhone = '',
    this.description = '',
    this.instagramUrl = '',
    this.facebookUrl = '',
    this.websiteUrl = '',
  });
}

enum PartnerStoreFailure {
  notFound,

  /// The store waits for its partner's activation: its state cannot change yet.
  pendingActivation,
  invalidName,
  invalidLocationOrCategory,
  invalidInstagram,
  invalidFacebook,
  invalidWebsite,
  invalidHours,
  invalidRequest,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class PartnerStoreException implements Exception {
  final PartnerStoreFailure reason;
  const PartnerStoreException(this.reason);
}

/// Administration's side of one partner store. Every rule (who may, which
/// category is still offered, what a valid week is) stays on the server.
abstract interface class PartnerStoreRepository {
  /// The store as the server has it now. Throws `notFound` when the partner
  /// no longer has it.
  Future<ManagedStore> load(String partnerId, String storeId);

  /// Saves the form over [store], keeping its map point.
  Future<void> save(String partnerId, ManagedStore store, StoreEdit edit);

  Future<void> setSuspended(String partnerId, String storeId, {required bool suspended});

  /// Replaces the whole week: exactly seven days.
  Future<void> setHours(String partnerId, String storeId, List<StoreDay> week);
}
