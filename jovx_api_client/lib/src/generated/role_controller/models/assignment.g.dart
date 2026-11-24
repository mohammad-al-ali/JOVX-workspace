// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assignment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Assignment _$AssignmentFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['roleKey'],
    disallowNullValues: const ['roleKey'],
  );
  return Assignment(
    roleKey: json['roleKey'] as String,
    additionalProperties:
        Assignment._extras(json, 'additionalProperties') == null
        ? const {}
        : Assignment._readExtras(
            Assignment._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AssignmentToJson(Assignment instance) =>
    <String, dynamic>{'roleKey': instance.roleKey};
