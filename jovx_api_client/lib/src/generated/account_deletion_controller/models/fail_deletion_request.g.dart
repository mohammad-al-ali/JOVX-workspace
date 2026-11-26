// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fail_deletion_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FailDeletionRequest _$FailDeletionRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['errorCode'],
    disallowNullValues: const ['errorCode'],
  );
  return FailDeletionRequest(
    errorCode: json['errorCode'] as String,
    additionalProperties:
        FailDeletionRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : FailDeletionRequest._readExtras(
            FailDeletionRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FailDeletionRequestToJson(
  FailDeletionRequest instance,
) => <String, dynamic>{'errorCode': instance.errorCode};
