// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrol_device_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EnrolDeviceRequest _$EnrolDeviceRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['installationId'],
    disallowNullValues: const ['installationId'],
  );
  return EnrolDeviceRequest(
    installationId: json['installationId'] as String,
    additionalProperties:
        EnrolDeviceRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : EnrolDeviceRequest._readExtras(
            EnrolDeviceRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EnrolDeviceRequestToJson(EnrolDeviceRequest instance) =>
    <String, dynamic>{'installationId': instance.installationId};
