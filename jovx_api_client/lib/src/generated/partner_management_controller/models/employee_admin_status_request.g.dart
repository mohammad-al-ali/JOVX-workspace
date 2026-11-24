// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_admin_status_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EmployeeAdminStatusRequest _$EmployeeAdminStatusRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['status'],
    disallowNullValues: const ['status', 'reason'],
  );
  return EmployeeAdminStatusRequest(
    status: json['status'] as String,
    reason: json['reason'] as String?,
    additionalProperties:
        EmployeeAdminStatusRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : EmployeeAdminStatusRequest._readExtras(
            EmployeeAdminStatusRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EmployeeAdminStatusRequestToJson(
  EmployeeAdminStatusRequest instance,
) => <String, dynamic>{'status': instance.status, 'reason': ?instance.reason};
