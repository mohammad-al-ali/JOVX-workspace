// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_points_banner.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminPointsBanner _$AdminPointsBannerFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['title', 'text', 'enabled', 'visible', 'updatedAt'],
    disallowNullValues: const [
      'title',
      'text',
      'enabled',
      'audience',
      'visible',
      'updatedAt',
    ],
  );
  return AdminPointsBanner(
    title: json['title'] as String,
    text: json['text'] as String,
    imageUrl: json['imageUrl'] as String?,
    enabled: json['enabled'] as bool,
    audience: AdminPointsBanner._read_audience(json['audience']),
    visible: json['visible'] as bool,
    updatedAt: AdminPointsBanner._read_updatedAt(json['updatedAt']),
    updatedBy: json['updatedBy'] as String?,
    additionalProperties:
        AdminPointsBanner._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminPointsBanner._readExtras(
            AdminPointsBanner._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminPointsBannerToJson(AdminPointsBanner instance) =>
    <String, dynamic>{
      'title': instance.title,
      'text': instance.text,
      'imageUrl': ?instance.imageUrl,
      'enabled': instance.enabled,
      'audience': ?AdminPointsBanner._write_audience(instance.audience),
      'visible': instance.visible,
      'updatedAt': ?AdminPointsBanner._write_updatedAt(instance.updatedAt),
      'updatedBy': ?instance.updatedBy,
    };
