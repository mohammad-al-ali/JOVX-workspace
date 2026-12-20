// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_reward_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicRewardPage _$PublicRewardPageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['items', 'total', 'offset', 'limit'],
    disallowNullValues: const ['items', 'total', 'offset', 'limit'],
  );
  return PublicRewardPage(
    items: (json['items'] as List<dynamic>)
        .map((e) => PublicRewardProduct.fromJson(e as Map<String, dynamic>))
        .toList(),
    total: PublicRewardPage._read_total(json['total']),
    offset: PublicRewardPage._read_offset(json['offset']),
    limit: PublicRewardPage._read_limit(json['limit']),
    additionalProperties:
        PublicRewardPage._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicRewardPage._readExtras(
            PublicRewardPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicRewardPageToJson(PublicRewardPage instance) =>
    <String, dynamic>{
      'items': instance.items.map((e) => e.toJson()).toList(),
      'total': ?PublicRewardPage._write_total(instance.total),
      'offset': ?PublicRewardPage._write_offset(instance.offset),
      'limit': ?PublicRewardPage._write_limit(instance.limit),
    };
