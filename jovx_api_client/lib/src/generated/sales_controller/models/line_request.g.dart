// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'line_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LineRequest _$LineRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['productId', 'quantity'],
    disallowNullValues: const ['productId', 'quantity'],
  );
  return LineRequest(
    productId: json['productId'] as String,
    quantity: LineRequest._read_quantity(json['quantity']),
    additionalProperties:
        LineRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : LineRequest._readExtras(
            LineRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LineRequestToJson(LineRequest instance) =>
    <String, dynamic>{
      'productId': instance.productId,
      'quantity': ?LineRequest._write_quantity(instance.quantity),
    };
