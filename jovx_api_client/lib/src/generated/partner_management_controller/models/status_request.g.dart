// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'status_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StatusRequest _$StatusRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['status'],
    disallowNullValues: const ['status'],
  );
  return StatusRequest(
    status: json['status'] as String,
    additionalProperties:
        StatusRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : StatusRequest._readExtras(
            StatusRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StatusRequestToJson(StatusRequest instance) =>
    <String, dynamic>{'status': instance.status};
