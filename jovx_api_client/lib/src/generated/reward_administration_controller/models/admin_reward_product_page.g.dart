// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_reward_product_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRewardProductPage _$AdminRewardProductPageFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['items', 'total', 'offset', 'limit'],
    disallowNullValues: const ['items', 'total', 'offset', 'limit'],
  );
  return AdminRewardProductPage(
    items: (json['items'] as List<dynamic>)
        .map((e) => AdminRewardProductView.fromJson(e as Map<String, dynamic>))
        .toList(),
    total: AdminRewardProductPage._read_total(json['total']),
    offset: AdminRewardProductPage._read_offset(json['offset']),
    limit: AdminRewardProductPage._read_limit(json['limit']),
    additionalProperties:
        AdminRewardProductPage._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminRewardProductPage._readExtras(
            AdminRewardProductPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminRewardProductPageToJson(
  AdminRewardProductPage instance,
) => <String, dynamic>{
  'items': instance.items.map((e) => e.toJson()).toList(),
  'total': ?AdminRewardProductPage._write_total(instance.total),
  'offset': ?AdminRewardProductPage._write_offset(instance.offset),
  'limit': ?AdminRewardProductPage._write_limit(instance.limit),
};
