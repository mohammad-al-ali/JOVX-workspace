// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_option.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreOption _$StoreOptionFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['id', 'name', 'active']);
  return StoreOption(
    id: json['id'] as String?,
    name: json['name'] as String?,
    active: json['active'] as bool?,
    additionalProperties:
        StoreOption._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreOption._readExtras(
            StoreOption._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreOptionToJson(StoreOption instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'name': ?instance.name,
      'active': ?instance.active,
    };
