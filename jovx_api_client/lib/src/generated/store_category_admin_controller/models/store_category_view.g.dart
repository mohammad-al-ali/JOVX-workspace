// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_category_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreCategoryView _$StoreCategoryViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'sortOrder',
      'hidden',
      'storeCount',
      'listedStoreCount',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'sortOrder',
      'hidden',
      'storeCount',
      'listedStoreCount',
    ],
  );
  return StoreCategoryView(
    id: json['id'] as String,
    name: json['name'] as String,
    iconUrl: json['iconUrl'] as String?,
    sortOrder: StoreCategoryView._read_sortOrder(json['sortOrder']),
    hidden: json['hidden'] as bool,
    storeCount: StoreCategoryView._read_storeCount(json['storeCount']),
    listedStoreCount: StoreCategoryView._read_listedStoreCount(
      json['listedStoreCount'],
    ),
    additionalProperties:
        StoreCategoryView._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreCategoryView._readExtras(
            StoreCategoryView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreCategoryViewToJson(StoreCategoryView instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'iconUrl': ?instance.iconUrl,
      'sortOrder': ?StoreCategoryView._write_sortOrder(instance.sortOrder),
      'hidden': instance.hidden,
      'storeCount': ?StoreCategoryView._write_storeCount(instance.storeCount),
      'listedStoreCount': ?StoreCategoryView._write_listedStoreCount(
        instance.listedStoreCount,
      ),
    };
