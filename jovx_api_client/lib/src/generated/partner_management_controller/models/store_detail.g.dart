// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreDetail _$StoreDetailFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'categoryId',
      'categoryName',
      'cityId',
      'cityName',
      'addressId',
      'addressName',
      'addressDetails',
      'contactPhone',
      'latitude',
      'longitude',
      'description',
      'logoReviewStatus',
      'status',
      'hours',
    ],
  );
  return StoreDetail(
    id: json['id'] as String?,
    name: json['name'] as String?,
    categoryId: json['categoryId'] as String?,
    categoryName: json['categoryName'] as String?,
    cityId: json['cityId'] as String?,
    cityName: json['cityName'] as String?,
    addressId: json['addressId'] as String?,
    addressName: json['addressName'] as String?,
    addressDetails: json['addressDetails'] as String?,
    contactPhone: json['contactPhone'] as String?,
    latitude: json['latitude'] as num?,
    longitude: json['longitude'] as num?,
    description: json['description'] as String?,
    logoUrl: json['logoUrl'] as String?,
    pendingLogoUrl: json['pendingLogoUrl'] as String?,
    logoReviewStatus: StoreDetail._read_logoReviewStatus(
      json['logoReviewStatus'],
    ),
    logoReviewReason: json['logoReviewReason'] as String?,
    instagramUrl: json['instagramUrl'] as String?,
    facebookUrl: json['facebookUrl'] as String?,
    websiteUrl: json['websiteUrl'] as String?,
    status: json['status'] as String?,
    hours: (json['hours'] as List<dynamic>?)
        ?.map((e) => StoreHours.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        StoreDetail._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreDetail._readExtras(
            StoreDetail._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreDetailToJson(StoreDetail instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'name': ?instance.name,
      'categoryId': ?instance.categoryId,
      'categoryName': ?instance.categoryName,
      'cityId': ?instance.cityId,
      'cityName': ?instance.cityName,
      'addressId': ?instance.addressId,
      'addressName': ?instance.addressName,
      'addressDetails': ?instance.addressDetails,
      'contactPhone': ?instance.contactPhone,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'description': ?instance.description,
      'logoUrl': ?instance.logoUrl,
      'pendingLogoUrl': ?instance.pendingLogoUrl,
      'logoReviewStatus': ?StoreDetail._write_logoReviewStatus(
        instance.logoReviewStatus,
      ),
      'logoReviewReason': ?instance.logoReviewReason,
      'instagramUrl': ?instance.instagramUrl,
      'facebookUrl': ?instance.facebookUrl,
      'websiteUrl': ?instance.websiteUrl,
      'status': ?instance.status,
      'hours': ?instance.hours?.map((e) => e.toJson()).toList(),
    };
