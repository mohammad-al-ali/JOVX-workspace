// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'points_amounts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PointsAmounts _$PointsAmountsFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['total', 'active', 'frozen']);
  return PointsAmounts(
    total: PointsAmounts._read_total(json['total']),
    active: PointsAmounts._read_active(json['active']),
    frozen: PointsAmounts._read_frozen(json['frozen']),
    additionalProperties:
        PointsAmounts._extras(json, 'additionalProperties') == null
        ? const {}
        : PointsAmounts._readExtras(
            PointsAmounts._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PointsAmountsToJson(PointsAmounts instance) =>
    <String, dynamic>{
      'total': ?PointsAmounts._write_total(instance.total),
      'active': ?PointsAmounts._write_active(instance.active),
      'frozen': ?PointsAmounts._write_frozen(instance.frozen),
    };
