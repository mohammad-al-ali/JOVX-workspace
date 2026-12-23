// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreRequest _$StoreRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'categoryId', 'cityId', 'addressId'],
    disallowNullValues: const [
      'name',
      'categoryId',
      'cityId',
      'addressId',
      'addressDetails',
      'contactPhone',
      'latitude',
      'longitude',
      'description',
    ],
  );
  return StoreRequest(
    name: json['name'] as String,
    categoryId: json['categoryId'] as String,
    cityId: json['cityId'] as String,
    addressId: json['addressId'] as String,
    addressDetails: json['addressDetails'] as String?,
    contactPhone: json['contactPhone'] as String?,
    latitude: json['latitude'] as num?,
    longitude: json['longitude'] as num?,
    description: json['description'] as String?,
    instagramUrl: json['instagramUrl'] as String?,
    facebookUrl: json['facebookUrl'] as String?,
    websiteUrl: json['websiteUrl'] as String?,
    additionalProperties:
        StoreRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreRequest._readExtras(
            StoreRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreRequestToJson(StoreRequest instance) =>
    <String, dynamic>{
      'name': instance.name,
      'categoryId': instance.categoryId,
      'cityId': instance.cityId,
      'addressId': instance.addressId,
      'addressDetails': ?instance.addressDetails,
      'contactPhone': ?instance.contactPhone,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'description': ?instance.description,
      'instagramUrl': ?instance.instagramUrl,
      'facebookUrl': ?instance.facebookUrl,
      'websiteUrl': ?instance.websiteUrl,
    };
