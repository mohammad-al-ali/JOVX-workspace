// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CategoryView _$CategoryViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['id', 'name', 'sortOrder', 'active'],
  );
  return CategoryView(
    id: json['id'] as String?,
    name: json['name'] as String?,
    sortOrder: CategoryView._read_sortOrder(json['sortOrder']),
    active: json['active'] as bool?,
    additionalProperties:
        CategoryView._extras(json, 'additionalProperties') == null
        ? const {}
        : CategoryView._readExtras(
            CategoryView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CategoryViewToJson(CategoryView instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'name': ?instance.name,
      'sortOrder': ?CategoryView._write_sortOrder(instance.sortOrder),
      'active': ?instance.active,
    };
