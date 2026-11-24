// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sellable_product_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SellableProductView _$SellableProductViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'name',
      'priceAmount',
      'memberPrice',
      'currency',
      'points',
      'stock',
      'outOfStock',
      'coverImageUrl',
    ],
  );
  return SellableProductView(
    id: json['id'] as String?,
    name: json['name'] as String?,
    priceAmount: SellableProductView._read_priceAmount(json['priceAmount']),
    memberPrice: SellableProductView._read_memberPrice(json['memberPrice']),
    currency: json['currency'] as String?,
    points: SellableProductView._read_points(json['points']),
    stock: SellableProductView._read_stock(json['stock']),
    outOfStock: json['outOfStock'] as bool?,
    coverImageUrl: json['coverImageUrl'] as String?,
    additionalProperties:
        SellableProductView._extras(json, 'additionalProperties') == null
        ? const {}
        : SellableProductView._readExtras(
            SellableProductView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SellableProductViewToJson(
  SellableProductView instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'name': ?instance.name,
  'priceAmount': ?SellableProductView._write_priceAmount(instance.priceAmount),
  'memberPrice': ?SellableProductView._write_memberPrice(instance.memberPrice),
  'currency': ?instance.currency,
  'points': ?SellableProductView._write_points(instance.points),
  'stock': ?SellableProductView._write_stock(instance.stock),
  'outOfStock': ?instance.outOfStock,
  'coverImageUrl': ?instance.coverImageUrl,
};
