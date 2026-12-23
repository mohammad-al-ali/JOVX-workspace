// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_warning.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StockWarning _$StockWarningFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['productId', 'name', 'requested', 'available'],
  );
  return StockWarning(
    productId: json['productId'] as String?,
    name: json['name'] as String?,
    requested: StockWarning._read_requested(json['requested']),
    available: StockWarning._read_available(json['available']),
    additionalProperties:
        StockWarning._extras(json, 'additionalProperties') == null
        ? const {}
        : StockWarning._readExtras(
            StockWarning._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StockWarningToJson(StockWarning instance) =>
    <String, dynamic>{
      'productId': ?instance.productId,
      'name': ?instance.name,
      'requested': ?StockWarning._write_requested(instance.requested),
      'available': ?StockWarning._write_available(instance.available),
    };
