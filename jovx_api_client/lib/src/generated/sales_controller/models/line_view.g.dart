// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'line_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LineView _$LineViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'productId',
      'name',
      'unitPrice',
      'unitMemberPrice',
      'unitPoints',
      'quantity',
      'lineNet',
      'linePoints',
    ],
  );
  return LineView(
    productId: json['productId'] as String?,
    name: json['name'] as String?,
    unitPrice: LineView._read_unitPrice(json['unitPrice']),
    unitMemberPrice: LineView._read_unitMemberPrice(json['unitMemberPrice']),
    unitPoints: LineView._read_unitPoints(json['unitPoints']),
    quantity: LineView._read_quantity(json['quantity']),
    lineNet: LineView._read_lineNet(json['lineNet']),
    linePoints: LineView._read_linePoints(json['linePoints']),
    additionalProperties: LineView._extras(json, 'additionalProperties') == null
        ? const {}
        : LineView._readExtras(LineView._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$LineViewToJson(LineView instance) => <String, dynamic>{
  'productId': ?instance.productId,
  'name': ?instance.name,
  'unitPrice': ?LineView._write_unitPrice(instance.unitPrice),
  'unitMemberPrice': ?LineView._write_unitMemberPrice(instance.unitMemberPrice),
  'unitPoints': ?LineView._write_unitPoints(instance.unitPoints),
  'quantity': ?LineView._write_quantity(instance.quantity),
  'lineNet': ?LineView._write_lineNet(instance.lineNet),
  'linePoints': ?LineView._write_linePoints(instance.linePoints),
};
