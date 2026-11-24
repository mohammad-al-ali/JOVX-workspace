// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_ref.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreRef _$StoreRefFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['id', 'name']);
  return StoreRef(
    id: json['id'] as String?,
    name: json['name'] as String?,
    additionalProperties: StoreRef._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreRef._readExtras(StoreRef._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$StoreRefToJson(StoreRef instance) => <String, dynamic>{
  'id': ?instance.id,
  'name': ?instance.name,
};
