// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reference_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReferenceRequest _$ReferenceRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name'],
    disallowNullValues: const ['name'],
  );
  return ReferenceRequest(
    name: json['name'] as String,
    additionalProperties:
        ReferenceRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ReferenceRequest._readExtras(
            ReferenceRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReferenceRequestToJson(ReferenceRequest instance) =>
    <String, dynamic>{'name': instance.name};
