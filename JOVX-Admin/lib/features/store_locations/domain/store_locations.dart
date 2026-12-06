/// One store of a partner on the Spring server, with what an edit must send
/// back unchanged (the server replaces the whole store on every edit).
final class PartnerStore {
  final String id;
  final String name;
  final String categoryId;
  final String categoryName;
  final String cityId;
  final String cityName;
  final String addressId;
  final String addressName;
  final String? addressDetails;
  final String? contactPhone;
  final String? description;
  final String status;
  final double? latitude;
  final double? longitude;

  const PartnerStore({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.cityId,
    required this.cityName,
    required this.addressId,
    required this.addressName,
    this.addressDetails,
    this.contactPhone,
    this.description,
    required this.status,
    this.latitude,
    this.longitude,
  });

  bool get hasLocation => latitude != null && longitude != null;

  PartnerStore at(double latitude, double longitude) => PartnerStore(
    id: id,
    name: name,
    categoryId: categoryId,
    categoryName: categoryName,
    cityId: cityId,
    cityName: cityName,
    addressId: addressId,
    addressName: addressName,
    addressDetails: addressDetails,
    contactPhone: contactPhone,
    description: description,
    status: status,
    latitude: latitude,
    longitude: longitude,
  );
}

enum StoreLocationFailure { notFound, invalid, forbidden, network, unknown }

final class StoreLocationException implements Exception {
  final StoreLocationFailure reason;
  const StoreLocationException(this.reason);
}

/// The server keeps six decimals (about 11 cm).
double roundCoordinate(double value) =>
    (value * 1000000).roundToDouble() / 1000000;

abstract interface class StoreLocationRepository {
  /// The partner's stores, as the server lists them.
  Future<List<PartnerStore>> stores(String partnerId);

  /// Saves [store] at the new point; returns the store as saved.
  Future<PartnerStore> setLocation(
    String partnerId,
    PartnerStore store,
    double latitude,
    double longitude,
  );
}
