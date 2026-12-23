// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_store_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicStoreItem _$PublicStoreItemFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'categoryId',
      'category',
      'discountPercent',
      'tier',
      'pointsPercent',
      'cityId',
      'cityName',
      'addressName',
      'hours',
      'favourite',
    ],
  );
  return PublicStoreItem(
    id: json['id'] as String?,
    name: json['name'] as String?,
    categoryId: json['categoryId'] as String?,
    category: json['category'] as String?,
    discountPercent: json['discountPercent'] as num?,
    tier: json['tier'] as String?,
    pointsPercent: PublicStoreItem._read_pointsPercent(json['pointsPercent']),
    logoUrl: json['logoUrl'] as String?,
    contactPhone: json['contactPhone'] as String?,
    whatsappPhone: json['whatsappPhone'] as String?,
    instagramUrl: json['instagramUrl'] as String?,
    facebookUrl: json['facebookUrl'] as String?,
    websiteUrl: json['websiteUrl'] as String?,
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
    distanceMeters: PublicStoreItem._read_distanceMeters(
      json['distanceMeters'],
    ),
    partnerId: json['partnerId'] as String?,
    ratingAverage: json['ratingAverage'] as num?,
    ratingCount: PublicStoreItem._read_ratingCount(json['ratingCount']),
    favourite: json['favourite'] as bool?,
    additionalProperties:
        PublicStoreItem._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicStoreItem._readExtras(
            PublicStoreItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicStoreItemToJson(PublicStoreItem instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'name': ?instance.name,
      'categoryId': ?instance.categoryId,
      'category': ?instance.category,
      'discountPercent': ?instance.discountPercent,
      'tier': ?instance.tier,
      'pointsPercent': ?PublicStoreItem._write_pointsPercent(
        instance.pointsPercent,
      ),
      'logoUrl': ?instance.logoUrl,
      'contactPhone': ?instance.contactPhone,
      'whatsappPhone': ?instance.whatsappPhone,
      'instagramUrl': ?instance.instagramUrl,
      'facebookUrl': ?instance.facebookUrl,
      'websiteUrl': ?instance.websiteUrl,
      'cityId': ?instance.cityId,
      'cityName': ?instance.cityName,
      'addressName': ?instance.addressName,
      'addressDetails': ?instance.addressDetails,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'description': ?instance.description,
      'hours': ?instance.hours?.map((e) => e.toJson()).toList(),
      'distanceMeters': ?PublicStoreItem._write_distanceMeters(
        instance.distanceMeters,
      ),
      'partnerId': ?instance.partnerId,
      'ratingAverage': ?instance.ratingAverage,
      'ratingCount': ?PublicStoreItem._write_ratingCount(instance.ratingCount),
      'favourite': ?instance.favourite,
    };
