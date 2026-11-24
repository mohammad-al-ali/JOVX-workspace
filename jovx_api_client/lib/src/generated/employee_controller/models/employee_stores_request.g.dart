// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_stores_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EmployeeStoresRequest _$EmployeeStoresRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['storeIds'],
    disallowNullValues: const ['storeIds'],
  );
  return EmployeeStoresRequest(
    storeIds: (json['storeIds'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties:
        EmployeeStoresRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : EmployeeStoresRequest._readExtras(
            EmployeeStoresRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EmployeeStoresRequestToJson(
  EmployeeStoresRequest instance,
) => <String, dynamic>{'storeIds': instance.storeIds};
