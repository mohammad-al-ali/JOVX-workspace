// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_permissions_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EmployeePermissionsRequest _$EmployeePermissionsRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['permissions'],
    disallowNullValues: const ['permissions'],
  );
  return EmployeePermissionsRequest(
    permissions: (json['permissions'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties:
        EmployeePermissionsRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : EmployeePermissionsRequest._readExtras(
            EmployeePermissionsRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EmployeePermissionsRequestToJson(
  EmployeePermissionsRequest instance,
) => <String, dynamic>{'permissions': instance.permissions};
