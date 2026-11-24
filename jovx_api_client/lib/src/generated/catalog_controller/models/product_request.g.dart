// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProductRequest _$ProductRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'categoryId',
      'name',
      'priceAmount',
      'points',
      'stockTracked',
    ],
    disallowNullValues: const [
      'categoryId',
      'name',
      'description',
      'priceAmount',
      'memberPriceAmount',
      'points',
      'stockTracked',
      'stock',
    ],
  );
  return ProductRequest(
    categoryId: json['categoryId'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    priceAmount: ProductRequest._read_priceAmount(json['priceAmount']),
    memberPriceAmount: ProductRequest._read_memberPriceAmount(
      json['memberPriceAmount'],
    ),
    points: ProductRequest._read_points(json['points']),
    stockTracked: json['stockTracked'] as bool,
    stock: ProductRequest._read_stock(json['stock']),
    additionalProperties:
        ProductRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ProductRequest._readExtras(
            ProductRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ProductRequestToJson(ProductRequest instance) =>
    <String, dynamic>{
      'categoryId': instance.categoryId,
      'name': instance.name,
      'description': ?instance.description,
      'priceAmount': ?ProductRequest._write_priceAmount(instance.priceAmount),
      'memberPriceAmount': ?ProductRequest._write_memberPriceAmount(
        instance.memberPriceAmount,
      ),
      'points': ?ProductRequest._write_points(instance.points),
      'stockTracked': instance.stockTracked,
      'stock': ?ProductRequest._write_stock(instance.stock),
    };
