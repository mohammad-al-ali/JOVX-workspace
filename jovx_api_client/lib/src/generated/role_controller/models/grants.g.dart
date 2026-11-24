// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grants.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Grants _$GrantsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['permissions'],
    disallowNullValues: const ['permissions'],
  );
  return Grants(
    permissions: (json['permissions'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties: Grants._extras(json, 'additionalProperties') == null
        ? const {}
        : Grants._readExtras(Grants._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$GrantsToJson(Grants instance) => <String, dynamic>{
  'permissions': instance.permissions,
};
