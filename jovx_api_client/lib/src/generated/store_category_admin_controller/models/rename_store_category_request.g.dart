// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rename_store_category_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RenameStoreCategoryRequest _$RenameStoreCategoryRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name'],
    disallowNullValues: const ['name'],
  );
  return RenameStoreCategoryRequest(
    name: json['name'] as String,
    additionalProperties:
        RenameStoreCategoryRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : RenameStoreCategoryRequest._readExtras(
            RenameStoreCategoryRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RenameStoreCategoryRequestToJson(
  RenameStoreCategoryRequest instance,
) => <String, dynamic>{'name': instance.name};
