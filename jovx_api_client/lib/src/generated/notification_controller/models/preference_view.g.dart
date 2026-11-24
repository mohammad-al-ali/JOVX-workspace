// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'preference_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PreferenceView _$PreferenceViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['kind', 'muted']);
  return PreferenceView(
    kind: json['kind'] as String?,
    muted: json['muted'] as bool?,
    additionalProperties:
        PreferenceView._extras(json, 'additionalProperties') == null
        ? const {}
        : PreferenceView._readExtras(
            PreferenceView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PreferenceViewToJson(PreferenceView instance) =>
    <String, dynamic>{'kind': ?instance.kind, 'muted': ?instance.muted};
