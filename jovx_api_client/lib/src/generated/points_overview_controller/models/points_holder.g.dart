// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'points_holder.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PointsHolder _$PointsHolderFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'kind',
      'id',
      'name',
      'memberNumber',
      'state',
      'points',
    ],
  );
  return PointsHolder(
    kind: PointsHolder._read_kind(json['kind']),
    id: json['id'] as String?,
    name: json['name'] as String?,
    memberNumber: json['memberNumber'] as String?,
    state: PointsHolder._read_state(json['state']),
    points: json['points'] == null
        ? null
        : PointsAmounts.fromJson(json['points'] as Map<String, dynamic>),
    additionalProperties:
        PointsHolder._extras(json, 'additionalProperties') == null
        ? const {}
        : PointsHolder._readExtras(
            PointsHolder._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PointsHolderToJson(PointsHolder instance) =>
    <String, dynamic>{
      'kind': ?PointsHolder._write_kind(instance.kind),
      'id': ?instance.id,
      'name': ?instance.name,
      'memberNumber': ?instance.memberNumber,
      'state': ?PointsHolder._write_state(instance.state),
      'points': ?instance.points?.toJson(),
    };
