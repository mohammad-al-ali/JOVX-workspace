// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_pin_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EmployeePinRequest _$EmployeePinRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['pin'],
    disallowNullValues: const ['pin'],
  );
  return EmployeePinRequest(
    pin: json['pin'] as String,
    additionalProperties:
        EmployeePinRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : EmployeePinRequest._readExtras(
            EmployeePinRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EmployeePinRequestToJson(EmployeePinRequest instance) =>
    <String, dynamic>{'pin': instance.pin};
