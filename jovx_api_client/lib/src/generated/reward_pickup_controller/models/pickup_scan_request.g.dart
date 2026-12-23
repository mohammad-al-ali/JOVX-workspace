// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pickup_scan_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PickupScanRequest _$PickupScanRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['code'],
    disallowNullValues: const ['code'],
  );
  return PickupScanRequest(
    code: json['code'] as String,
    additionalProperties:
        PickupScanRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PickupScanRequest._readExtras(
            PickupScanRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PickupScanRequestToJson(PickupScanRequest instance) =>
    <String, dynamic>{'code': instance.code};
