// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CartView _$CartViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['stores']);
  return CartView(
    stores: (json['stores'] as List<dynamic>?)
        ?.map((e) => CartStoreView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties: CartView._extras(json, 'additionalProperties') == null
        ? const {}
        : CartView._readExtras(CartView._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$CartViewToJson(CartView instance) => <String, dynamic>{
  'stores': ?instance.stores?.map((e) => e.toJson()).toList(),
};
