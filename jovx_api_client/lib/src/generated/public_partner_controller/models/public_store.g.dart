// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_store.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicStore _$PublicStoreFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'category',
      'discountPercent',
      'contactPhone',
      'cityId',
      'cityName',
      'addressName',
      'addressDetails',
      'latitude',
      'longitude',
      'description',
      'hours',
    ],
  );
  return PublicStore(
    id: json['id'] as String?,
    name: json['name'] as String?,
    category: json['category'] as String?,
    discountPercent: json['discountPercent'] as num?,
    contactPhone: json['contactPhone'] as String?,
    cityId: json['cityId'] as String?,
    cityName: json['cityName'] as String?,
    addressName: json['addressName'] as String?,
    addressDetails: json['addressDetails'] as String?,
    latitude: json['latitude'] as num?,
    longitude: json['longitude'] as num?,
    description: json['description'] as String?,
    hours: (json['hours'] as List<dynamic>?)
        ?.map((e) => StoreHours.fromJson(e as Map<String, dynamic>))
        .toList(),
    logoUrl: json['logoUrl'] as String?,
    instagramUrl: json['instagramUrl'] as String?,
    facebookUrl: json['facebookUrl'] as String?,
    websiteUrl: json['websiteUrl'] as String?,
    additionalProperties:
        PublicStore._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicStore._readExtras(
            PublicStore._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicStoreToJson(PublicStore instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'name': ?instance.name,
      'category': ?instance.category,
      'discountPercent': ?instance.discountPercent,
      'contactPhone': ?instance.contactPhone,
      'cityId': ?instance.cityId,
      'cityName': ?instance.cityName,
      'addressName': ?instance.addressName,
      'addressDetails': ?instance.addressDetails,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'description': ?instance.description,
      'hours': ?instance.hours?.map((e) => e.toJson()).toList(),
      'logoUrl': ?instance.logoUrl,
      'instagramUrl': ?instance.instagramUrl,
      'facebookUrl': ?instance.facebookUrl,
      'websiteUrl': ?instance.websiteUrl,
    };
