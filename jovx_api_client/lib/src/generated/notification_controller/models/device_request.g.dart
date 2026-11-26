// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeviceRequest _$DeviceRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['token', 'platform'],
    disallowNullValues: const ['token', 'platform'],
  );
  return DeviceRequest(
    token: json['token'] as String,
    platform: DeviceRequest._read_platform(json['platform']),
    appVersion: json['appVersion'] as String?,
    locale: json['locale'] as String?,
    additionalProperties:
        DeviceRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : DeviceRequest._readExtras(
            DeviceRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeviceRequestToJson(DeviceRequest instance) =>
    <String, dynamic>{
      'token': instance.token,
      'platform': ?DeviceRequest._write_platform(instance.platform),
      'appVersion': ?instance.appVersion,
      'locale': ?instance.locale,
    };
