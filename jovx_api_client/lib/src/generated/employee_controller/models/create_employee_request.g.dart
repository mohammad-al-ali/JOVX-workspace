// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_employee_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateEmployeeRequest _$CreateEmployeeRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'phone', 'pin', 'storeIds', 'permissions'],
    disallowNullValues: const [
      'name',
      'phone',
      'pin',
      'storeIds',
      'permissions',
    ],
  );
  return CreateEmployeeRequest(
    name: json['name'] as String,
    phone: json['phone'] as String,
    pin: json['pin'] as String,
    storeIds: (json['storeIds'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    permissions: (json['permissions'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties:
        CreateEmployeeRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateEmployeeRequest._readExtras(
            CreateEmployeeRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateEmployeeRequestToJson(
  CreateEmployeeRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'phone': instance.phone,
  'pin': instance.pin,
  'storeIds': instance.storeIds,
  'permissions': instance.permissions,
};
