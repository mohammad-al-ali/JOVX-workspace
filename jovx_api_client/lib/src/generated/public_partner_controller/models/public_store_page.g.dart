// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_store_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicStorePage _$PublicStorePageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['total', 'offset', 'limit', 'day', 'items'],
  );
  return PublicStorePage(
    total: PublicStorePage._read_total(json['total']),
    offset: PublicStorePage._read_offset(json['offset']),
    limit: PublicStorePage._read_limit(json['limit']),
    day: json['day'] as String?,
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => PublicStoreItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PublicStorePage._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicStorePage._readExtras(
            PublicStorePage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicStorePageToJson(PublicStorePage instance) =>
    <String, dynamic>{
      'total': ?PublicStorePage._write_total(instance.total),
      'offset': ?PublicStorePage._write_offset(instance.offset),
      'limit': ?PublicStorePage._write_limit(instance.limit),
      'day': ?instance.day,
      'items': ?instance.items?.map((e) => e.toJson()).toList(),
    };
