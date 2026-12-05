// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'star_count.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StarCount _$StarCountFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['stars', 'count'],
    disallowNullValues: const ['stars', 'count'],
  );
  return StarCount(
    stars: StarCount._read_stars(json['stars']),
    count: StarCount._read_count(json['count']),
    additionalProperties:
        StarCount._extras(json, 'additionalProperties') == null
        ? const {}
        : StarCount._readExtras(
            StarCount._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StarCountToJson(StarCount instance) => <String, dynamic>{
  'stars': ?StarCount._write_stars(instance.stars),
  'count': ?StarCount._write_count(instance.count),
};
