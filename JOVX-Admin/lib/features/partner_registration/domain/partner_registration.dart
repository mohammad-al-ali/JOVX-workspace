/// One entry of a server list (a city or a store category).
class LookupOption {
  final String id;
  final String name;
  const LookupOption(this.id, this.name);
}

/// A street/area that belongs to one city.
class AddressOption {
  final String id;
  final String cityId;
  final String name;
  const AddressOption(this.id, this.cityId, this.name);
}

/// The lists the add-partner form offers. Categories hidden by administration
/// are already excluded by the server.
class RegistrationOptions {
  final List<LookupOption> cities;
  final List<AddressOption> addresses;
  final List<LookupOption> categories;

  /// The city and area administration chose as the usual ones; null while none.
  final String? defaultCityId;
  final String? defaultAddressId;
  const RegistrationOptions({
    required this.cities,
    required this.addresses,
    required this.categories,
    this.defaultCityId,
    this.defaultAddressId,
  });

  List<AddressOption> addressesOf(String cityId) =>
      addresses.where((a) => a.cityId == cityId).toList();
}

/// What an administrator types to add a partner. Deliberately has no
/// `toString`/equality: it carries the temporary PIN and must not be kept.
class NewPartner {
  final String name;
  final String categoryId;
  final String phone;
  final String pin;
  final num discountPercent;
  final String cityId;
  final String addressId;
  final String addressDetails;

  /// The number customers use on WhatsApp (not the login phone); blank: none.
  final String contactPhone;
  const NewPartner({
    required this.name,
    required this.categoryId,
    required this.phone,
    required this.pin,
    required this.discountPercent,
    required this.cityId,
    required this.addressId,
    this.addressDetails = '',
    this.contactPhone = '',
  });
}

/// Why adding (or activating) a partner was refused, in the server's terms.
enum PartnerRegistrationFailure {
  invalidLocationOrCategory,
  phoneTaken,
  invalidPhone,
  invalidDiscount,
  weakPin,
  invalidRequest,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class PartnerRegistrationException implements Exception {
  final PartnerRegistrationFailure reason;
  const PartnerRegistrationException(this.reason);
}

/// The partner exists (still PENDING) but could not be activated. Retry only
/// the activation with [partnerId]; creating again would duplicate it.
class PartnerNotActivatedException extends PartnerRegistrationException {
  final String partnerId;
  const PartnerNotActivatedException(this.partnerId, super.reason);
}

abstract interface class PartnerRegistrationRepository {
  Future<RegistrationOptions> options();

  /// Creates the partner and activates it. Throws
  /// [PartnerNotActivatedException] if only the activation failed, any other
  /// [PartnerRegistrationException] if nothing was created. Returns its id.
  Future<String> register(NewPartner partner);

  /// Activates an already created partner (the retry after a failed activation).
  Future<void> activate(String partnerId);
}
