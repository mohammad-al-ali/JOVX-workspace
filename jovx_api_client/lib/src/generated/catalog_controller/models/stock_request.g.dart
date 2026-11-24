// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StockRequest _$StockRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['stock']);
  return StockRequest(
    stock: StockRequest._read_stock(json['stock']),
    additionalProperties:
        StockRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : StockRequest._readExtras(
            StockRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StockRequestToJson(StockRequest instance) =>
    <String, dynamic>{'stock': ?StockRequest._write_stock(instance.stock)};
