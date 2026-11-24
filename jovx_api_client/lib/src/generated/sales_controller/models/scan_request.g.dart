// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ScanRequest _$ScanRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['storeId', 'code'],
    disallowNullValues: const ['storeId', 'code'],
  );
  return ScanRequest(
    storeId: json['storeId'] as String,
    code: json['code'] as String,
    additionalProperties:
        ScanRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ScanRequest._readExtras(
            ScanRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ScanRequestToJson(ScanRequest instance) =>
    <String, dynamic>{'storeId': instance.storeId, 'code': instance.code};
