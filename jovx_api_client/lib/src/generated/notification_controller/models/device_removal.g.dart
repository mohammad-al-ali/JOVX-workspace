// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_removal.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeviceRemoval _$DeviceRemovalFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['token'],
    disallowNullValues: const ['token'],
  );
  return DeviceRemoval(
    token: json['token'] as String,
    additionalProperties:
        DeviceRemoval._extras(json, 'additionalProperties') == null
        ? const {}
        : DeviceRemoval._readExtras(
            DeviceRemoval._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeviceRemovalToJson(DeviceRemoval instance) =>
    <String, dynamic>{'token': instance.token};
