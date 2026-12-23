/// The partner's own store on the Spring API: its public details and working hours.
/// Owner decision 2026-12-20: a partner has one store for now, so the app shows the
/// stores the server returns and offers no way to add another.
abstract interface class PartnerStoreRepository {
  Future<List<PartnerStore>> stores();

  /// Cities, neighbourhoods and store categories the form may choose from.
  Future<PartnerStoreOptions> options();

  Future<void> save(String storeId, PartnerStoreDraft draft);

  /// Sends [filePath] as the store's new logo. It waits for administration; the approved
  /// logo stays public until the new one is approved. Returns the server's logo state.
  Future<PartnerStoreLogo> uploadLogo(String storeId, String filePath);

  /// Removes one step, newest first: a waiting logo, else a refusal note, else the approved logo.
  /// Not safe to retry blindly.
  Future<PartnerStoreLogo> removeLogo(String storeId);

  /// Replaces the whole week; [days] must hold the seven weekdays.
  Future<void> saveHours(String storeId, List<PartnerDayHours> days);
}

/// One weekday: 1 is Monday … 7 is Sunday. Times are "HH:mm" in Damascus time and null
/// when [closed]. A closing time before the opening time means after midnight.
final class PartnerDayHours {
  const PartnerDayHours({required this.weekday, required this.closed, this.opensAt, this.closesAt});

  final int weekday;
  final bool closed;
  final String? opensAt;
  final String? closesAt;
}

/// Where the store's logo stands with administration. The server's word: NONE, PENDING,
/// APPROVED or REJECTED.
enum PartnerLogoStatus { none, pending, approved, rejected }

/// The logo state the server returns after an upload or a removal.
final class PartnerStoreLogo {
  const PartnerStoreLogo({this.logoUrl, this.pendingLogoUrl, this.status = PartnerLogoStatus.none, this.reason = ''});

  /// The approved logo members see; null while the store has none.
  final String? logoUrl;

  /// A new logo waiting for administration; not public yet.
  final String? pendingLogoUrl;
  final PartnerLogoStatus status;

  /// Why the last submission was refused; empty unless [status] is rejected.
  final String reason;
}

final class PartnerStore {
  const PartnerStore({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.cityId,
    required this.cityName,
    required this.addressId,
    required this.addressName,
    required this.addressDetails,
    required this.contactPhone,
    required this.description,
    required this.status,
    required this.hours,
    this.latitude,
    this.longitude,
    this.logo = const PartnerStoreLogo(),
    this.instagramUrl = '',
    this.facebookUrl = '',
    this.websiteUrl = '',
  });

  final String id;
  final String name;
  final String categoryId;
  final String categoryName;
  final String cityId;
  final String cityName;
  final String addressId;
  final String addressName;
  final String addressDetails;
  final String contactPhone;
  final String description;

  /// The server's word: ACTIVE, PENDING or SUSPENDED.
  final String status;

  /// Empty while no hours were ever set.
  final List<PartnerDayHours> hours;
  final double? latitude;
  final double? longitude;
  final PartnerStoreLogo logo;
  final String instagramUrl;
  final String facebookUrl;
  final String websiteUrl;
}

final class PartnerStoreChoice {
  const PartnerStoreChoice(this.id, this.name);
  final String id;
  final String name;
}

final class PartnerStoreAddress {
  const PartnerStoreAddress(this.id, this.cityId, this.name);
  final String id;
  final String cityId;
  final String name;
}

final class PartnerStoreOptions {
  const PartnerStoreOptions({required this.cities, required this.addresses, required this.categories});
  final List<PartnerStoreChoice> cities;
  final List<PartnerStoreAddress> addresses;
  final List<PartnerStoreChoice> categories;
}

/// What the form sends. The server validates and decides.
final class PartnerStoreDraft {
  const PartnerStoreDraft({
    required this.name,
    required this.categoryId,
    required this.cityId,
    required this.addressId,
    this.addressDetails = '',
    this.contactPhone = '',
    this.description = '',
    this.latitude,
    this.longitude,
    this.instagramUrl = '',
    this.facebookUrl = '',
    this.websiteUrl = '',
  });

  final String name;
  final String categoryId;
  final String cityId;
  final String addressId;
  final String addressDetails;
  final String contactPhone;
  final String description;
  final double? latitude;
  final double? longitude;

  /// Empty clears the link on the server; the server checks the address.
  final String instagramUrl;
  final String facebookUrl;
  final String websiteUrl;
}
