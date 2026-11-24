// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'setting_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SettingView _$SettingViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['kind', 'audience', 'enabled']);
  return SettingView(
    kind: json['kind'] as String?,
    audience: SettingView._read_audience(json['audience']),
    enabled: json['enabled'] as bool?,
    additionalProperties:
        SettingView._extras(json, 'additionalProperties') == null
        ? const {}
        : SettingView._readExtras(
            SettingView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SettingViewToJson(SettingView instance) =>
    <String, dynamic>{
      'kind': ?instance.kind,
      'audience': ?SettingView._write_audience(instance.audience),
      'enabled': ?instance.enabled,
    };
