// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sale_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SaleRequest _$SaleRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'scanId', 'kind'],
    disallowNullValues: const [
      'requestId',
      'scanId',
      'kind',
      'lines',
      'grossAmount',
      'discountPercent',
      'points',
      'freeLines',
    ],
  );
  return SaleRequest(
    requestId: json['requestId'] as String,
    scanId: json['scanId'] as String,
    kind: SaleRequest._read_kind(json['kind']),
    lines: (json['lines'] as List<dynamic>?)
        ?.map((e) => LineRequest.fromJson(e as Map<String, dynamic>))
        .toList(),
    grossAmount: SaleRequest._read_grossAmount(json['grossAmount']),
    discountPercent: json['discountPercent'] as num?,
    points: SaleRequest._read_points(json['points']),
    freeLines: (json['freeLines'] as List<dynamic>?)
        ?.map((e) => FreeLineRequest.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        SaleRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : SaleRequest._readExtras(
            SaleRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SaleRequestToJson(SaleRequest instance) =>
    <String, dynamic>{
      'requestId': instance.requestId,
      'scanId': instance.scanId,
      'kind': ?SaleRequest._write_kind(instance.kind),
      'lines': ?instance.lines?.map((e) => e.toJson()).toList(),
      'grossAmount': ?SaleRequest._write_grossAmount(instance.grossAmount),
      'discountPercent': ?instance.discountPercent,
      'points': ?SaleRequest._write_points(instance.points),
      'freeLines': ?instance.freeLines?.map((e) => e.toJson()).toList(),
    };
