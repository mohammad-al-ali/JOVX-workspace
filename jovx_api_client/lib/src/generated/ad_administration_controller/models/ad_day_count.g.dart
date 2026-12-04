// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_day_count.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdDayCount _$AdDayCountFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['day', 'placement', 'views', 'clicks'],
    disallowNullValues: const ['day', 'placement', 'views', 'clicks'],
  );
  return AdDayCount(
    day: json['day'] as String,
    placement: AdDayCount._read_placement(json['placement']),
    views: AdDayCount._read_views(json['views']),
    clicks: AdDayCount._read_clicks(json['clicks']),
    additionalProperties:
        AdDayCount._extras(json, 'additionalProperties') == null
        ? const {}
        : AdDayCount._readExtras(
            AdDayCount._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdDayCountToJson(AdDayCount instance) =>
    <String, dynamic>{
      'day': instance.day,
      'placement': ?AdDayCount._write_placement(instance.placement),
      'views': ?AdDayCount._write_views(instance.views),
      'clicks': ?AdDayCount._write_clicks(instance.clicks),
    };
