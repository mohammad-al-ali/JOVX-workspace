// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_item_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CartItemRequest _$CartItemRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['quantity'],
    disallowNullValues: const ['quantity'],
  );
  return CartItemRequest(
    quantity: CartItemRequest._read_quantity(json['quantity']),
    additionalProperties:
        CartItemRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CartItemRequest._readExtras(
            CartItemRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CartItemRequestToJson(CartItemRequest instance) =>
    <String, dynamic>{
      'quantity': ?CartItemRequest._write_quantity(instance.quantity),
    };
