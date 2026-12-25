// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'save_points_banner_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SavePointsBannerRequest _$SavePointsBannerRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['enabled'],
    disallowNullValues: const ['title', 'text', 'enabled', 'audience'],
  );
  return SavePointsBannerRequest(
    title: json['title'] as String?,
    text: json['text'] as String?,
    enabled: json['enabled'] as bool,
    audience: SavePointsBannerRequest._read_audience(json['audience']),
    additionalProperties:
        SavePointsBannerRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : SavePointsBannerRequest._readExtras(
            SavePointsBannerRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SavePointsBannerRequestToJson(
  SavePointsBannerRequest instance,
) => <String, dynamic>{
  'title': ?instance.title,
  'text': ?instance.text,
  'enabled': instance.enabled,
  'audience': ?SavePointsBannerRequest._write_audience(instance.audience),
};
