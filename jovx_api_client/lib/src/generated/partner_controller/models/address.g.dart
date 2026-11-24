// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Address _$AddressFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['id', 'cityId', 'name']);
  return Address(
    id: json['id'] as String?,
    cityId: json['cityId'] as String?,
    name: json['name'] as String?,
    additionalProperties: Address._extras(json, 'additionalProperties') == null
        ? const {}
        : Address._readExtras(Address._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$AddressToJson(Address instance) => <String, dynamic>{
  'id': ?instance.id,
  'cityId': ?instance.cityId,
  'name': ?instance.name,
};
