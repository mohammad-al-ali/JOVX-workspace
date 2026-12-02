// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrolled_device.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EnrolledDevice _$EnrolledDeviceFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'deviceId',
      'secret',
      'stepSeconds',
      'serverTime',
      'expiresAt',
    ],
  );
  return EnrolledDevice(
    deviceId: json['deviceId'] as String?,
    secret: json['secret'] as String?,
    stepSeconds: EnrolledDevice._read_stepSeconds(json['stepSeconds']),
    serverTime: EnrolledDevice._read_serverTime(json['serverTime']),
    expiresAt: EnrolledDevice._read_expiresAt(json['expiresAt']),
    additionalProperties:
        EnrolledDevice._extras(json, 'additionalProperties') == null
        ? const {}
        : EnrolledDevice._readExtras(
            EnrolledDevice._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EnrolledDeviceToJson(EnrolledDevice instance) =>
    <String, dynamic>{
      'deviceId': ?instance.deviceId,
      'secret': ?instance.secret,
      'stepSeconds': ?EnrolledDevice._write_stepSeconds(instance.stepSeconds),
      'serverTime': ?EnrolledDevice._write_serverTime(instance.serverTime),
      'expiresAt': ?EnrolledDevice._write_expiresAt(instance.expiresAt),
    };
