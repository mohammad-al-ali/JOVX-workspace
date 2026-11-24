// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reference.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Reference _$ReferenceFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['id', 'name']);
  return Reference(
    id: json['id'] as String?,
    name: json['name'] as String?,
    additionalProperties:
        Reference._extras(json, 'additionalProperties') == null
        ? const {}
        : Reference._readExtras(
            Reference._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReferenceToJson(Reference instance) => <String, dynamic>{
  'id': ?instance.id,
  'name': ?instance.name,
};
