// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_cell_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LocationCellView _$LocationCellViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['southLatitude', 'westLongitude', 'memberCount'],
    disallowNullValues: const ['southLatitude', 'westLongitude', 'memberCount'],
  );
  return LocationCellView(
    southLatitude: json['southLatitude'] as num,
    westLongitude: json['westLongitude'] as num,
    memberCount: LocationCellView._read_memberCount(json['memberCount']),
    additionalProperties:
        LocationCellView._extras(json, 'additionalProperties') == null
        ? const {}
        : LocationCellView._readExtras(
            LocationCellView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LocationCellViewToJson(LocationCellView instance) =>
    <String, dynamic>{
      'southLatitude': instance.southLatitude,
      'westLongitude': instance.westLongitude,
      'memberCount': ?LocationCellView._write_memberCount(instance.memberCount),
    };
