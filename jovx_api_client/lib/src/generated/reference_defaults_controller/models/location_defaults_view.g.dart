// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_defaults_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LocationDefaultsView _$LocationDefaultsViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'cityId',
      'cityName',
      'addressId',
      'addressName',
    ],
  );
  return LocationDefaultsView(
    cityId: json['cityId'] as String?,
    cityName: json['cityName'] as String?,
    addressId: json['addressId'] as String?,
    addressName: json['addressName'] as String?,
    additionalProperties:
        LocationDefaultsView._extras(json, 'additionalProperties') == null
        ? const {}
        : LocationDefaultsView._readExtras(
            LocationDefaultsView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LocationDefaultsViewToJson(
  LocationDefaultsView instance,
) => <String, dynamic>{
  'cityId': ?instance.cityId,
  'cityName': ?instance.cityName,
  'addressId': ?instance.addressId,
  'addressName': ?instance.addressName,
};
