// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_store_category.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicStoreCategory _$PublicStoreCategoryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name', 'storeCount'],
    disallowNullValues: const ['id', 'name', 'storeCount'],
  );
  return PublicStoreCategory(
    id: json['id'] as String,
    name: json['name'] as String,
    iconUrl: json['iconUrl'] as String?,
    storeCount: PublicStoreCategory._read_storeCount(json['storeCount']),
    additionalProperties:
        PublicStoreCategory._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicStoreCategory._readExtras(
            PublicStoreCategory._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicStoreCategoryToJson(
  PublicStoreCategory instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'iconUrl': ?instance.iconUrl,
  'storeCount': ?PublicStoreCategory._write_storeCount(instance.storeCount),
};
