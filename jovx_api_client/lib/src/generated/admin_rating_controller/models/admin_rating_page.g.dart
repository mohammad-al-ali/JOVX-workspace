// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_rating_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRatingPage _$AdminRatingPageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['total', 'offset', 'limit', 'items'],
    disallowNullValues: const ['total', 'offset', 'limit', 'items'],
  );
  return AdminRatingPage(
    total: AdminRatingPage._read_total(json['total']),
    offset: AdminRatingPage._read_offset(json['offset']),
    limit: AdminRatingPage._read_limit(json['limit']),
    items: (json['items'] as List<dynamic>)
        .map((e) => AdminRatingView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        AdminRatingPage._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminRatingPage._readExtras(
            AdminRatingPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminRatingPageToJson(AdminRatingPage instance) =>
    <String, dynamic>{
      'total': ?AdminRatingPage._write_total(instance.total),
      'offset': ?AdminRatingPage._write_offset(instance.offset),
      'limit': ?AdminRatingPage._write_limit(instance.limit),
      'items': instance.items.map((e) => e.toJson()).toList(),
    };
