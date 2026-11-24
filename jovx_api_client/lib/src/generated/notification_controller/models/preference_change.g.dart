// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'preference_change.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PreferenceChange _$PreferenceChangeFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['kind', 'muted'],
    disallowNullValues: const ['kind', 'muted'],
  );
  return PreferenceChange(
    kind: json['kind'] as String,
    muted: json['muted'] as bool,
    additionalProperties:
        PreferenceChange._extras(json, 'additionalProperties') == null
        ? const {}
        : PreferenceChange._readExtras(
            PreferenceChange._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PreferenceChangeToJson(PreferenceChange instance) =>
    <String, dynamic>{'kind': instance.kind, 'muted': instance.muted};
