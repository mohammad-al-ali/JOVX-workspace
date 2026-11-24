// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_defaults_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LocationDefaultsRequest _$LocationDefaultsRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['cityId', 'addressId'],
    disallowNullValues: const ['cityId', 'addressId'],
  );
  return LocationDefaultsRequest(
    cityId: json['cityId'] as String,
    addressId: json['addressId'] as String,
    additionalProperties:
        LocationDefaultsRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : LocationDefaultsRequest._readExtras(
            LocationDefaultsRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LocationDefaultsRequestToJson(
  LocationDefaultsRequest instance,
) => <String, dynamic>{
  'cityId': instance.cityId,
  'addressId': instance.addressId,
};
