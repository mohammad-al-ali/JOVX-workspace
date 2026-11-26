// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'deletion_request_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeletionRequestView _$DeletionRequestViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'requestRef',
      'status',
      'source',
      'requestedAt',
      'updatedAt',
      'completedAt',
      'errorCode',
    ],
    disallowNullValues: const [
      'id',
      'requestRef',
      'status',
      'source',
      'requestedAt',
      'updatedAt',
    ],
  );
  return DeletionRequestView(
    id: json['id'] as String,
    requestRef: json['requestRef'] as String,
    status: DeletionRequestView._read_status(json['status']),
    source: DeletionRequestView._read_source(json['source']),
    requestedAt: DeletionRequestView._read_requestedAt(json['requestedAt']),
    updatedAt: DeletionRequestView._read_updatedAt(json['updatedAt']),
    completedAt: DeletionRequestView._read_completedAt(json['completedAt']),
    errorCode: json['errorCode'] as String?,
    additionalProperties:
        DeletionRequestView._extras(json, 'additionalProperties') == null
        ? const {}
        : DeletionRequestView._readExtras(
            DeletionRequestView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeletionRequestViewToJson(
  DeletionRequestView instance,
) => <String, dynamic>{
  'id': instance.id,
  'requestRef': instance.requestRef,
  'status': ?DeletionRequestView._write_status(instance.status),
  'source': ?DeletionRequestView._write_source(instance.source),
  'requestedAt': ?DeletionRequestView._write_requestedAt(instance.requestedAt),
  'updatedAt': ?DeletionRequestView._write_updatedAt(instance.updatedAt),
  'completedAt': DeletionRequestView._write_completedAt(instance.completedAt),
  'errorCode': instance.errorCode,
};
