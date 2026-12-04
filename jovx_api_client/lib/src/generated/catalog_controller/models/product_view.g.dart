// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProductView _$ProductViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'storeId',
      'storeName',
      'categoryId',
      'categoryName',
      'name',
      'description',
      'priceAmount',
      'currency',
      'customMemberPrice',
      'memberPriceAmount',
      'minimumPoints',
      'points',
      'memberPoints',
      'stockTracked',
      'stock',
      'reviewStatus',
      'reviewReason',
      'published',
      'visibleToMembers',
      'version',
      'images',
      'updatedAt',
    ],
  );
  return ProductView(
    id: json['id'] as String?,
    storeId: json['storeId'] as String?,
    storeName: json['storeName'] as String?,
    categoryId: json['categoryId'] as String?,
    categoryName: json['categoryName'] as String?,
    name: json['name'] as String?,
    description: json['description'] as String?,
    priceAmount: ProductView._read_priceAmount(json['priceAmount']),
    currency: json['currency'] as String?,
    customMemberPrice: json['customMemberPrice'] as bool?,
    memberPriceAmount: ProductView._read_memberPriceAmount(
      json['memberPriceAmount'],
    ),
    minimumPoints: ProductView._read_minimumPoints(json['minimumPoints']),
    points: ProductView._read_points(json['points']),
    memberPoints: ProductView._read_memberPoints(json['memberPoints']),
    stockTracked: json['stockTracked'] as bool?,
    stock: ProductView._read_stock(json['stock']),
    reviewStatus: ProductView._read_reviewStatus(json['reviewStatus']),
    reviewReason: json['reviewReason'] as String?,
    published: json['published'] as bool?,
    visibleToMembers: json['visibleToMembers'] as bool?,
    version: ProductView._read_version(json['version']),
    images: (json['images'] as List<dynamic>?)
        ?.map((e) => ImageView.fromJson(e as Map<String, dynamic>))
        .toList(),
    updatedAt: ProductView._read_updatedAt(json['updatedAt']),
    additionalProperties:
        ProductView._extras(json, 'additionalProperties') == null
        ? const {}
        : ProductView._readExtras(
            ProductView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ProductViewToJson(
  ProductView instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'storeId': ?instance.storeId,
  'storeName': ?instance.storeName,
  'categoryId': ?instance.categoryId,
  'categoryName': ?instance.categoryName,
  'name': ?instance.name,
  'description': ?instance.description,
  'priceAmount': ?ProductView._write_priceAmount(instance.priceAmount),
  'currency': ?instance.currency,
  'customMemberPrice': ?instance.customMemberPrice,
  'memberPriceAmount': ?ProductView._write_memberPriceAmount(
    instance.memberPriceAmount,
  ),
  'minimumPoints': ?ProductView._write_minimumPoints(instance.minimumPoints),
  'points': ?ProductView._write_points(instance.points),
  'memberPoints': ?ProductView._write_memberPoints(instance.memberPoints),
  'stockTracked': ?instance.stockTracked,
  'stock': ?ProductView._write_stock(instance.stock),
  'reviewStatus': ?ProductView._write_reviewStatus(instance.reviewStatus),
  'reviewReason': ?instance.reviewReason,
  'published': ?instance.published,
  'visibleToMembers': ?instance.visibleToMembers,
  'version': ?ProductView._write_version(instance.version),
  'images': ?instance.images?.map((e) => e.toJson()).toList(),
  'updatedAt': ?ProductView._write_updatedAt(instance.updatedAt),
};
