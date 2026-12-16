// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_settings_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationSettingsRequest _$NotificationSettingsRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['changes'],
    disallowNullValues: const ['changes'],
  );
  return NotificationSettingsRequest(
    changes: (json['changes'] as List<dynamic>)
        .map((e) => SettingChange.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        NotificationSettingsRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : NotificationSettingsRequest._readExtras(
            NotificationSettingsRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$NotificationSettingsRequestToJson(
  NotificationSettingsRequest instance,
) => <String, dynamic>{
  'changes': instance.changes.map((e) => e.toJson()).toList(),
};
