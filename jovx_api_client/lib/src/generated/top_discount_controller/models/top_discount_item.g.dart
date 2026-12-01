// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'top_discount_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TopDiscountItem _$TopDiscountItemFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'productId',
      'name',
      'storeId',
      'storeName',
      'categoryId',
      'categoryName',
      'priceAmount',
      'memberPriceAmount',
      'currency',
      'discountPercent',
      'points',
      'imageUrls',
      'featured',
    ],
  );
  return TopDiscountItem(
    productId: json['productId'] as String?,
    name: json['name'] as String?,
    storeId: json['storeId'] as String?,
    storeName: json['storeName'] as String?,
    categoryId: json['categoryId'] as String?,
    categoryName: json['categoryName'] as String?,
    priceAmount: TopDiscountItem._read_priceAmount(json['priceAmount']),
    memberPriceAmount: TopDiscountItem._read_memberPriceAmount(
      json['memberPriceAmount'],
    ),
    currency: json['currency'] as String?,
    discountPercent: TopDiscountItem._read_discountPercent(
      json['discountPercent'],
    ),
    points: TopDiscountItem._read_points(json['points']),
    imageUrls: (json['imageUrls'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    featured: json['featured'] as bool?,
    additionalProperties:
        TopDiscountItem._extras(json, 'additionalProperties') == null
        ? const {}
        : TopDiscountItem._readExtras(
            TopDiscountItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TopDiscountItemToJson(TopDiscountItem instance) =>
    <String, dynamic>{
      'productId': ?instance.productId,
      'name': ?instance.name,
      'storeId': ?instance.storeId,
      'storeName': ?instance.storeName,
      'categoryId': ?instance.categoryId,
      'categoryName': ?instance.categoryName,
      'priceAmount': ?TopDiscountItem._write_priceAmount(instance.priceAmount),
      'memberPriceAmount': ?TopDiscountItem._write_memberPriceAmount(
        instance.memberPriceAmount,
      ),
      'currency': ?instance.currency,
      'discountPercent': ?TopDiscountItem._write_discountPercent(
        instance.discountPercent,
      ),
      'points': ?TopDiscountItem._write_points(instance.points),
      'imageUrls': ?instance.imageUrls,
      'featured': ?instance.featured,
    };
