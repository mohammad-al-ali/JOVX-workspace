// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeviceStatus _$DeviceStatusFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'deviceId',
      'stepSeconds',
      'serverTime',
      'expiresAt',
    ],
  );
  return DeviceStatus(
    deviceId: json['deviceId'] as String?,
    stepSeconds: DeviceStatus._read_stepSeconds(json['stepSeconds']),
    serverTime: DeviceStatus._read_serverTime(json['serverTime']),
    expiresAt: DeviceStatus._read_expiresAt(json['expiresAt']),
    additionalProperties:
        DeviceStatus._extras(json, 'additionalProperties') == null
        ? const {}
        : DeviceStatus._readExtras(
            DeviceStatus._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeviceStatusToJson(DeviceStatus instance) =>
    <String, dynamic>{
      'deviceId': ?instance.deviceId,
      'stepSeconds': ?DeviceStatus._write_stepSeconds(instance.stepSeconds),
      'serverTime': ?DeviceStatus._write_serverTime(instance.serverTime),
      'expiresAt': ?DeviceStatus._write_expiresAt(instance.expiresAt),
    };
