// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_deletion_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminDeletionView _$AdminDeletionViewFromJson(Map<String, dynamic> json) {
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
      'memberId',
      'memberNumber',
      'memberName',
      'memberPhone',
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
  return AdminDeletionView(
    id: json['id'] as String,
    requestRef: json['requestRef'] as String,
    status: AdminDeletionView._read_status(json['status']),
    source: AdminDeletionView._read_source(json['source']),
    requestedAt: AdminDeletionView._read_requestedAt(json['requestedAt']),
    updatedAt: AdminDeletionView._read_updatedAt(json['updatedAt']),
    completedAt: AdminDeletionView._read_completedAt(json['completedAt']),
    errorCode: json['errorCode'] as String?,
    memberId: json['memberId'] as String?,
    memberNumber: json['memberNumber'] as String?,
    memberName: json['memberName'] as String?,
    memberPhone: json['memberPhone'] as String?,
    additionalProperties:
        AdminDeletionView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminDeletionView._readExtras(
            AdminDeletionView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminDeletionViewToJson(
  AdminDeletionView instance,
) => <String, dynamic>{
  'id': instance.id,
  'requestRef': instance.requestRef,
  'status': ?AdminDeletionView._write_status(instance.status),
  'source': ?AdminDeletionView._write_source(instance.source),
  'requestedAt': ?AdminDeletionView._write_requestedAt(instance.requestedAt),
  'updatedAt': ?AdminDeletionView._write_updatedAt(instance.updatedAt),
  'completedAt': AdminDeletionView._write_completedAt(instance.completedAt),
  'errorCode': instance.errorCode,
  'memberId': instance.memberId,
  'memberNumber': instance.memberNumber,
  'memberName': instance.memberName,
  'memberPhone': instance.memberPhone,
};
