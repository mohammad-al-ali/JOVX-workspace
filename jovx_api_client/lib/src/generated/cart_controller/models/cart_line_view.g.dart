// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_line_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CartLineView _$CartLineViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'productId',
      'name',
      'quantity',
      'priceAmount',
      'memberPrice',
      'currency',
      'points',
      'outOfStock',
      'available',
    ],
  );
  return CartLineView(
    productId: json['productId'] as String?,
    name: json['name'] as String?,
    quantity: CartLineView._read_quantity(json['quantity']),
    priceAmount: CartLineView._read_priceAmount(json['priceAmount']),
    memberPrice: CartLineView._read_memberPrice(json['memberPrice']),
    currency: json['currency'] as String?,
    points: CartLineView._read_points(json['points']),
    stock: CartLineView._read_stock(json['stock']),
    outOfStock: json['outOfStock'] as bool?,
    available: json['available'] as bool?,
    coverImageUrl: json['coverImageUrl'] as String?,
    additionalProperties:
        CartLineView._extras(json, 'additionalProperties') == null
        ? const {}
        : CartLineView._readExtras(
            CartLineView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CartLineViewToJson(CartLineView instance) =>
    <String, dynamic>{
      'productId': ?instance.productId,
      'name': ?instance.name,
      'quantity': ?CartLineView._write_quantity(instance.quantity),
      'priceAmount': ?CartLineView._write_priceAmount(instance.priceAmount),
      'memberPrice': ?CartLineView._write_memberPrice(instance.memberPrice),
      'currency': ?instance.currency,
      'points': ?CartLineView._write_points(instance.points),
      'stock': ?CartLineView._write_stock(instance.stock),
      'outOfStock': ?instance.outOfStock,
      'available': ?instance.available,
      'coverImageUrl': ?instance.coverImageUrl,
    };
