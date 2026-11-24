// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_product_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicProductPage _$PublicProductPageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['total', 'offset', 'limit', 'items'],
  );
  return PublicProductPage(
    total: PublicProductPage._read_total(json['total']),
    offset: PublicProductPage._read_offset(json['offset']),
    limit: PublicProductPage._read_limit(json['limit']),
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => PublicProductView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PublicProductPage._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicProductPage._readExtras(
            PublicProductPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicProductPageToJson(PublicProductPage instance) =>
    <String, dynamic>{
      'total': ?PublicProductPage._write_total(instance.total),
      'offset': ?PublicProductPage._write_offset(instance.offset),
      'limit': ?PublicProductPage._write_limit(instance.limit),
      'items': ?instance.items?.map((e) => e.toJson()).toList(),
    };
