// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'featured_partner_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FeaturedPartnerItem _$FeaturedPartnerItemFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'storeId',
      'name',
      'categoryId',
      'category',
      'discountPercent',
      'tier',
      'pointsPercent',
      'cityId',
      'cityName',
      'storeCount',
    ],
  );
  return FeaturedPartnerItem(
    storeId: json['storeId'] as String?,
    name: json['name'] as String?,
    categoryId: json['categoryId'] as String?,
    category: json['category'] as String?,
    discountPercent: json['discountPercent'] as num?,
    tier: json['tier'] as String?,
    pointsPercent: FeaturedPartnerItem._read_pointsPercent(
      json['pointsPercent'],
    ),
    logoUrl: json['logoUrl'] as String?,
    cityId: json['cityId'] as String?,
    cityName: json['cityName'] as String?,
    storeCount: FeaturedPartnerItem._read_storeCount(json['storeCount']),
    partnerId: json['partnerId'] as String?,
    ratingAverage: json['ratingAverage'] as num?,
    ratingCount: FeaturedPartnerItem._read_ratingCount(json['ratingCount']),
    distanceMeters: FeaturedPartnerItem._read_distanceMeters(
      json['distanceMeters'],
    ),
    whatsappPhone: json['whatsappPhone'] as String?,
    additionalProperties:
        FeaturedPartnerItem._extras(json, 'additionalProperties') == null
        ? const {}
        : FeaturedPartnerItem._readExtras(
            FeaturedPartnerItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FeaturedPartnerItemToJson(
  FeaturedPartnerItem instance,
) => <String, dynamic>{
  'storeId': ?instance.storeId,
  'name': ?instance.name,
  'categoryId': ?instance.categoryId,
  'category': ?instance.category,
  'discountPercent': ?instance.discountPercent,
  'tier': ?instance.tier,
  'pointsPercent': ?FeaturedPartnerItem._write_pointsPercent(
    instance.pointsPercent,
  ),
  'logoUrl': ?instance.logoUrl,
  'cityId': ?instance.cityId,
  'cityName': ?instance.cityName,
  'storeCount': ?FeaturedPartnerItem._write_storeCount(instance.storeCount),
  'partnerId': ?instance.partnerId,
  'ratingAverage': ?instance.ratingAverage,
  'ratingCount': ?FeaturedPartnerItem._write_ratingCount(instance.ratingCount),
  'distanceMeters': ?FeaturedPartnerItem._write_distanceMeters(
    instance.distanceMeters,
  ),
  'whatsappPhone': ?instance.whatsappPhone,
};
