// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_deletion_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateDeletionRequest _$CreateDeletionRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['currentPin'],
    disallowNullValues: const ['currentPin', 'source'],
  );
  return CreateDeletionRequest(
    currentPin: json['currentPin'] as String,
    source: CreateDeletionRequest._read_source(json['source']),
    additionalProperties:
        CreateDeletionRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateDeletionRequest._readExtras(
            CreateDeletionRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateDeletionRequestToJson(
  CreateDeletionRequest instance,
) => <String, dynamic>{
  'currentPin': instance.currentPin,
  'source': ?CreateDeletionRequest._write_source(instance.source),
};
