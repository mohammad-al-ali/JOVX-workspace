// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_placement_count.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdPlacementCount _$AdPlacementCountFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['placement', 'views', 'clicks'],
    disallowNullValues: const ['placement', 'views', 'clicks'],
  );
  return AdPlacementCount(
    placement: AdPlacementCount._read_placement(json['placement']),
    views: AdPlacementCount._read_views(json['views']),
    clicks: AdPlacementCount._read_clicks(json['clicks']),
    additionalProperties:
        AdPlacementCount._extras(json, 'additionalProperties') == null
        ? const {}
        : AdPlacementCount._readExtras(
            AdPlacementCount._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdPlacementCountToJson(AdPlacementCount instance) =>
    <String, dynamic>{
      'placement': ?AdPlacementCount._write_placement(instance.placement),
      'views': ?AdPlacementCount._write_views(instance.views),
      'clicks': ?AdPlacementCount._write_clicks(instance.clicks),
    };
