// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_created_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EmployeeCreatedResponse _$EmployeeCreatedResponseFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'userId',
      'role',
      'status',
      'relatedEntity',
      'relatedId',
      'storeIds',
      'permissions',
    ],
  );
  return EmployeeCreatedResponse(
    userId: json['userId'] as String?,
    role: json['role'] as String?,
    status: json['status'] as String?,
    relatedEntity: json['relatedEntity'] as String?,
    relatedId: json['relatedId'] as String?,
    storeIds: (json['storeIds'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    permissions: (json['permissions'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    additionalProperties:
        EmployeeCreatedResponse._extras(json, 'additionalProperties') == null
        ? const {}
        : EmployeeCreatedResponse._readExtras(
            EmployeeCreatedResponse._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EmployeeCreatedResponseToJson(
  EmployeeCreatedResponse instance,
) => <String, dynamic>{
  'userId': ?instance.userId,
  'role': ?instance.role,
  'status': ?instance.status,
  'relatedEntity': ?instance.relatedEntity,
  'relatedId': ?instance.relatedId,
  'storeIds': ?instance.storeIds,
  'permissions': ?instance.permissions,
};
