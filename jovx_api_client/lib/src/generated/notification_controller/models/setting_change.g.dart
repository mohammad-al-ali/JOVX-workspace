// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'setting_change.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SettingChange _$SettingChangeFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['kind', 'enabled'],
    disallowNullValues: const ['kind', 'enabled'],
  );
  return SettingChange(
    kind: json['kind'] as String,
    enabled: json['enabled'] as bool,
    additionalProperties:
        SettingChange._extras(json, 'additionalProperties') == null
        ? const {}
        : SettingChange._readExtras(
            SettingChange._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SettingChangeToJson(SettingChange instance) =>
    <String, dynamic>{'kind': instance.kind, 'enabled': instance.enabled};
