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
    disallowNullValues: const ['title', 'text', 'enabled'],
  );
  return SavePointsBannerRequest(
    title: json['title'] as String?,
    text: json['text'] as String?,
    enabled: json['enabled'] as bool,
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
};
