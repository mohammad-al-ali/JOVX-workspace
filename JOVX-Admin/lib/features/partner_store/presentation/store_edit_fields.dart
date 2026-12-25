import 'package:flutter/widgets.dart';

import '../domain/partner_store.dart';

/// The boxes the server may refuse by name.
enum StoreBox { name, instagram, facebook, website }

/// What the administrator typed and chose in the store form, starting from
/// the stored store. Lives as long as the page.
class StoreEditFields {
  StoreEditFields(ManagedStore store)
    : name = TextEditingController(text: store.name),
      description = TextEditingController(text: store.description),
      addressDetails = TextEditingController(text: store.addressDetails),
      phone = TextEditingController(text: store.contactPhone),
      instagram = TextEditingController(text: store.instagramUrl),
      facebook = TextEditingController(text: store.facebookUrl),
      website = TextEditingController(text: store.websiteUrl),
      categoryId = _orNull(store.categoryId),
      cityId = _orNull(store.cityId),
      addressId = _orNull(store.addressId);

  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController addressDetails;
  final TextEditingController phone;
  final TextEditingController instagram;
  final TextEditingController facebook;
  final TextEditingController website;
  String? categoryId;
  String? cityId;
  String? addressId;

  /// What the server refused, shown on the box until it is edited.
  final serverErrors = <StoreBox, String>{};

  /// Something was typed or chosen since the page opened.
  bool touched = false;

  static String? _orNull(String value) => value.isEmpty ? null : value;

  /// Only after the form passed its checks.
  StoreEdit toEdit() => StoreEdit(
    name: name.text,
    categoryId: categoryId!,
    cityId: cityId!,
    addressId: addressId!,
    addressDetails: addressDetails.text,
    contactPhone: phone.text,
    description: description.text,
    instagramUrl: instagram.text,
    facebookUrl: facebook.text,
    websiteUrl: website.text,
  );

  void dispose() {
    for (final box in [name, description, addressDetails, phone, instagram, facebook, website]) {
      box.dispose();
    }
  }
}
