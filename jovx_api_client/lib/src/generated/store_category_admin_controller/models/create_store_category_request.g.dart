// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_store_category_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateStoreCategoryRequest _$CreateStoreCategoryRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'name'],
    disallowNullValues: const ['requestId', 'name'],
  );
  return CreateStoreCategoryRequest(
    requestId: json['requestId'] as String,
    name: json['name'] as String,
    additionalProperties:
        CreateStoreCategoryRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateStoreCategoryRequest._readExtras(
            CreateStoreCategoryRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateStoreCategoryRequestToJson(
  CreateStoreCategoryRequest instance,
) => <String, dynamic>{'requestId': instance.requestId, 'name': instance.name};
