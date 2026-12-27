// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_placement_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdPlacementRequest _$AdPlacementRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['enabled'],
    disallowNullValues: const ['enabled', 'audience'],
  );
  return AdPlacementRequest(
    enabled: json['enabled'] as bool,
    audience: AdPlacementRequest._read_audience(json['audience']),
    additionalProperties:
        AdPlacementRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : AdPlacementRequest._readExtras(
            AdPlacementRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdPlacementRequestToJson(AdPlacementRequest instance) =>
    <String, dynamic>{
      'enabled': instance.enabled,
      'audience': ?AdPlacementRequest._write_audience(instance.audience),
    };
