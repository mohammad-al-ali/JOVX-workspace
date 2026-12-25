import 'package:flutter/widgets.dart';

import '../../../core/utils/admin_numbers.dart';
import '../domain/partner_registration.dart';
import 'temporary_pin.dart';

/// The boxes of the add-partner form, in the order they are shown.
enum PartnerField { name, category, city, address, phone, pin, discount }

/// What the administrator typed and chose so far. Lives as long as the page.
class PartnerCreateFields {
  PartnerCreateFields({String? pin}) : pin = TextEditingController(text: pin ?? newTemporaryPin());

  final name = TextEditingController();
  final phone = TextEditingController();
  final contactPhone = TextEditingController();
  final TextEditingController pin;
  final discount = TextEditingController(text: '10');
  final addressDetails = TextEditingController();
  String? categoryId;
  String? cityId;
  String? addressId;

  /// Where each box sits on the page, to scroll a refused one into view.
  final anchors = {for (final field in PartnerField.values) field: GlobalKey()};

  /// What the server refused, shown on the box until it is edited.
  final serverErrors = <PartnerField, String>{};

  /// The boxes the last check refused.
  final invalid = <PartnerField>{};

  PartnerField? get firstInvalid {
    for (final field in PartnerField.values) {
      if (invalid.contains(field) || serverErrors.containsKey(field)) return field;
    }
    return null;
  }

  bool get touched => name.text.trim().isNotEmpty || phone.text.trim().isNotEmpty;

  /// Chooses what leaves no real choice: administration's usual city and area,
  /// or the only entry of a list.
  void applyDefaults(RegistrationOptions options) {
    if (options.categories.length == 1) categoryId = options.categories.single.id;
    cityId = options.cities.any((c) => c.id == options.defaultCityId)
        ? options.defaultCityId
        : (options.cities.length == 1 ? options.cities.single.id : null);
    addressId = cityId == null ? null : _usualAddress(options, cityId!);
  }

  /// Called when the city changes: an area of another city is not kept.
  void cityChanged(RegistrationOptions options, String? city) {
    cityId = city;
    addressId = city == null ? null : _usualAddress(options, city);
  }

  static String? _usualAddress(RegistrationOptions options, String city) {
    final areas = options.addressesOf(city);
    if (areas.any((a) => a.id == options.defaultAddressId)) return options.defaultAddressId;
    return areas.length == 1 ? areas.single.id : null;
  }

  String get loginPhone => phone.text.replaceAll(RegExp(r'[\s-]'), '');

  /// Only after the form passed its checks.
  NewPartner toPartner() => NewPartner(
    name: name.text,
    categoryId: categoryId!,
    phone: loginPhone,
    pin: pin.text.trim(),
    discountPercent: parseAdminDecimal(discount.text)!,
    cityId: cityId!,
    addressId: addressId!,
    addressDetails: addressDetails.text,
    contactPhone: contactPhone.text,
  );

  void dispose() {
    for (final box in [name, phone, contactPhone, pin, discount, addressDetails]) {
      box.dispose();
    }
  }
}
