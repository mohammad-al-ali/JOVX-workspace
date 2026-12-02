// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_contact_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeviceContactRequest _$DeviceContactRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['deviceId'],
    disallowNullValues: const ['deviceId'],
  );
  return DeviceContactRequest(
    deviceId: json['deviceId'] as String,
    additionalProperties:
        DeviceContactRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : DeviceContactRequest._readExtras(
            DeviceContactRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeviceContactRequestToJson(
  DeviceContactRequest instance,
) => <String, dynamic>{'deviceId': instance.deviceId};
