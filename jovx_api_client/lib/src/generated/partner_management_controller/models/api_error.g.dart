// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'api_error.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ApiError _$ApiErrorFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['code', 'status'],
    disallowNullValues: const ['code', 'status'],
  );
  return ApiError(
    code: json['code'] as String,
    status: ApiError._read_status(json['status']),
    additionalProperties: ApiError._extras(json, 'additionalProperties') == null
        ? const {}
        : ApiError._readExtras(ApiError._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$ApiErrorToJson(ApiError instance) => <String, dynamic>{
  'code': instance.code,
  'status': ?ApiError._write_status(instance.status),
};
