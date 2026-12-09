// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_product_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicProductView _$PublicProductViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'description',
      'categoryId',
      'categoryName',
      'priceAmount',
      'memberPriceAmount',
      'discountPercent',
      'currency',
      'points',
      'outOfStock',
      'imageUrls',
      'storeId',
      'storeName',
      'cityName',
      'favourite',
    ],
  );
  return PublicProductView(
    id: json['id'] as String?,
    name: json['name'] as String?,
    description: json['description'] as String?,
    categoryId: json['categoryId'] as String?,
    categoryName: json['categoryName'] as String?,
    priceAmount: PublicProductView._read_priceAmount(json['priceAmount']),
    memberPriceAmount: PublicProductView._read_memberPriceAmount(
      json['memberPriceAmount'],
    ),
    discountPercent: PublicProductView._read_discountPercent(
      json['discountPercent'],
    ),
    currency: json['currency'] as String?,
    points: PublicProductView._read_points(json['points']),
    outOfStock: json['outOfStock'] as bool?,
    imageUrls: (json['imageUrls'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    storeId: json['storeId'] as String?,
    storeName: json['storeName'] as String?,
    cityName: json['cityName'] as String?,
    favourite: json['favourite'] as bool?,
    additionalProperties:
        PublicProductView._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicProductView._readExtras(
            PublicProductView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicProductViewToJson(
  PublicProductView instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'name': ?instance.name,
  'description': ?instance.description,
  'categoryId': ?instance.categoryId,
  'categoryName': ?instance.categoryName,
  'priceAmount': ?PublicProductView._write_priceAmount(instance.priceAmount),
  'memberPriceAmount': ?PublicProductView._write_memberPriceAmount(
    instance.memberPriceAmount,
  ),
  'discountPercent': ?PublicProductView._write_discountPercent(
    instance.discountPercent,
  ),
  'currency': ?instance.currency,
  'points': ?PublicProductView._write_points(instance.points),
  'outOfStock': ?instance.outOfStock,
  'imageUrls': ?instance.imageUrls,
  'storeId': ?instance.storeId,
  'storeName': ?instance.storeName,
  'cityName': ?instance.cityName,
  'favourite': ?instance.favourite,
};
