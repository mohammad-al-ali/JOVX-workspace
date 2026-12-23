// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_points_banner.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberPointsBanner _$MemberPointsBannerFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['visible'],
    disallowNullValues: const ['visible'],
  );
  return MemberPointsBanner(
    visible: json['visible'] as bool,
    title: json['title'] as String?,
    text: json['text'] as String?,
    imageUrl: json['imageUrl'] as String?,
    additionalProperties:
        MemberPointsBanner._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberPointsBanner._readExtras(
            MemberPointsBanner._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberPointsBannerToJson(MemberPointsBanner instance) =>
    <String, dynamic>{
      'visible': instance.visible,
      'title': ?instance.title,
      'text': ?instance.text,
      'imageUrl': ?instance.imageUrl,
    };
