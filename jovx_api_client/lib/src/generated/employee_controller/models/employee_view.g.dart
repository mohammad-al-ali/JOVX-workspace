// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EmployeeView _$EmployeeViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'userId',
      'name',
      'phone',
      'status',
      'storeIds',
      'permissions',
      'suspendedByAdministration',
      'administrationReason',
    ],
  );
  return EmployeeView(
    userId: json['userId'] as String?,
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    status: json['status'] as String?,
    storeIds: (json['storeIds'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    permissions: (json['permissions'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    suspendedByAdministration: json['suspendedByAdministration'] as bool?,
    administrationReason: json['administrationReason'] as String?,
    additionalProperties:
        EmployeeView._extras(json, 'additionalProperties') == null
        ? const {}
        : EmployeeView._readExtras(
            EmployeeView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EmployeeViewToJson(EmployeeView instance) =>
    <String, dynamic>{
      'userId': ?instance.userId,
      'name': ?instance.name,
      'phone': ?instance.phone,
      'status': ?instance.status,
      'storeIds': ?instance.storeIds,
      'permissions': ?instance.permissions,
      'suspendedByAdministration': ?instance.suspendedByAdministration,
      'administrationReason': ?instance.administrationReason,
    };
