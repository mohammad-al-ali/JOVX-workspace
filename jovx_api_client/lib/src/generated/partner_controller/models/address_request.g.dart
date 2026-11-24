// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AddressRequest _$AddressRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['cityId', 'name'],
    disallowNullValues: const ['cityId', 'name'],
  );
  return AddressRequest(
    cityId: json['cityId'] as String,
    name: json['name'] as String,
    additionalProperties:
        AddressRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : AddressRequest._readExtras(
            AddressRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AddressRequestToJson(AddressRequest instance) =>
    <String, dynamic>{'cityId': instance.cityId, 'name': instance.name};
