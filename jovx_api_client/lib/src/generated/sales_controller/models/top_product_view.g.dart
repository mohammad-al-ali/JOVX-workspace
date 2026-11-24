// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'top_product_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TopProductView _$TopProductViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['productId', 'name', 'quantity', 'net'],
  );
  return TopProductView(
    productId: json['productId'] as String?,
    name: json['name'] as String?,
    quantity: TopProductView._read_quantity(json['quantity']),
    net: TopProductView._read_net(json['net']),
    additionalProperties:
        TopProductView._extras(json, 'additionalProperties') == null
        ? const {}
        : TopProductView._readExtras(
            TopProductView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TopProductViewToJson(TopProductView instance) =>
    <String, dynamic>{
      'productId': ?instance.productId,
      'name': ?instance.name,
      'quantity': ?TopProductView._write_quantity(instance.quantity),
      'net': ?TopProductView._write_net(instance.net),
    };
