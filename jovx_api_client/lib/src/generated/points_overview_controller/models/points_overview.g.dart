// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'points_overview.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PointsOverview _$PointsOverviewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['all', 'partners', 'members', 'holders'],
  );
  return PointsOverview(
    all: json['all'] == null
        ? null
        : PointsAmounts.fromJson(json['all'] as Map<String, dynamic>),
    partners: json['partners'] == null
        ? null
        : PointsAmounts.fromJson(json['partners'] as Map<String, dynamic>),
    members: json['members'] == null
        ? null
        : PointsAmounts.fromJson(json['members'] as Map<String, dynamic>),
    holders: (json['holders'] as List<dynamic>?)
        ?.map((e) => PointsHolder.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PointsOverview._extras(json, 'additionalProperties') == null
        ? const {}
        : PointsOverview._readExtras(
            PointsOverview._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PointsOverviewToJson(PointsOverview instance) =>
    <String, dynamic>{
      'all': ?instance.all?.toJson(),
      'partners': ?instance.partners?.toJson(),
      'members': ?instance.members?.toJson(),
      'holders': ?instance.holders?.map((e) => e.toJson()).toList(),
    };
