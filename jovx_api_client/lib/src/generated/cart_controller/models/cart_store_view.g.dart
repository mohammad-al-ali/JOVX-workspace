// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_store_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CartStoreView _$CartStoreViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['storeId', 'storeName', 'expiresAt', 'items'],
  );
  return CartStoreView(
    storeId: json['storeId'] as String?,
    storeName: json['storeName'] as String?,
    expiresAt: CartStoreView._read_expiresAt(json['expiresAt']),
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => CartLineView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        CartStoreView._extras(json, 'additionalProperties') == null
        ? const {}
        : CartStoreView._readExtras(
            CartStoreView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CartStoreViewToJson(CartStoreView instance) =>
    <String, dynamic>{
      'storeId': ?instance.storeId,
      'storeName': ?instance.storeName,
      'expiresAt': ?CartStoreView._write_expiresAt(instance.expiresAt),
      'items': ?instance.items?.map((e) => e.toJson()).toList(),
    };
