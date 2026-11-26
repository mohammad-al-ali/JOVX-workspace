// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'avatar_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AvatarView _$AvatarViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['avatarUrl'],
    disallowNullValues: const ['avatarUrl'],
  );
  return AvatarView(
    avatarUrl: json['avatarUrl'] as String,
    additionalProperties:
        AvatarView._extras(json, 'additionalProperties') == null
        ? const {}
        : AvatarView._readExtras(
            AvatarView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AvatarViewToJson(AvatarView instance) =>
    <String, dynamic>{'avatarUrl': instance.avatarUrl};
