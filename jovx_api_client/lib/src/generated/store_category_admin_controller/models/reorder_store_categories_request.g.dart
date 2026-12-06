// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reorder_store_categories_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReorderStoreCategoriesRequest _$ReorderStoreCategoriesRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['ids'],
    disallowNullValues: const ['ids'],
  );
  return ReorderStoreCategoriesRequest(
    ids: (json['ids'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties:
        ReorderStoreCategoriesRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : ReorderStoreCategoriesRequest._readExtras(
            ReorderStoreCategoriesRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReorderStoreCategoriesRequestToJson(
  ReorderStoreCategoriesRequest instance,
) => <String, dynamic>{'ids': instance.ids};
