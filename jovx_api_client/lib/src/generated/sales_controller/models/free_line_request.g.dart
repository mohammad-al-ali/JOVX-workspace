// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'free_line_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FreeLineRequest _$FreeLineRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'grossAmount'],
    disallowNullValues: const [
      'name',
      'grossAmount',
      'discountPercent',
      'points',
    ],
  );
  return FreeLineRequest(
    name: json['name'] as String,
    grossAmount: FreeLineRequest._read_grossAmount(json['grossAmount']),
    discountPercent: json['discountPercent'] as num?,
    points: FreeLineRequest._read_points(json['points']),
    additionalProperties:
        FreeLineRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : FreeLineRequest._readExtras(
            FreeLineRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FreeLineRequestToJson(FreeLineRequest instance) =>
    <String, dynamic>{
      'name': instance.name,
      'grossAmount': ?FreeLineRequest._write_grossAmount(instance.grossAmount),
      'discountPercent': ?instance.discountPercent,
      'points': ?FreeLineRequest._write_points(instance.points),
    };
