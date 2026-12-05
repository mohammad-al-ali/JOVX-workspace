// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_store_category_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicStoreCategoryList _$PublicStoreCategoryListFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['items'],
    disallowNullValues: const ['items'],
  );
  return PublicStoreCategoryList(
    items: (json['items'] as List<dynamic>)
        .map((e) => PublicStoreCategory.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PublicStoreCategoryList._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicStoreCategoryList._readExtras(
            PublicStoreCategoryList._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicStoreCategoryListToJson(
  PublicStoreCategoryList instance,
) => <String, dynamic>{'items': instance.items.map((e) => e.toJson()).toList()};
