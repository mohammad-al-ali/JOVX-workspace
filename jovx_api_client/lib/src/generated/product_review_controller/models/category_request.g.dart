// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CategoryRequest _$CategoryRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'sortOrder', 'active'],
    disallowNullValues: const ['name', 'sortOrder', 'active'],
  );
  return CategoryRequest(
    name: json['name'] as String,
    sortOrder: CategoryRequest._read_sortOrder(json['sortOrder']),
    active: json['active'] as bool,
    additionalProperties:
        CategoryRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CategoryRequest._readExtras(
            CategoryRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CategoryRequestToJson(CategoryRequest instance) =>
    <String, dynamic>{
      'name': instance.name,
      'sortOrder': ?CategoryRequest._write_sortOrder(instance.sortOrder),
      'active': instance.active,
    };
