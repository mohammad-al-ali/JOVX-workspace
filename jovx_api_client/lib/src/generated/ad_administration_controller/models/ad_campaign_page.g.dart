// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_campaign_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdCampaignPage _$AdCampaignPageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['items', 'total', 'offset', 'limit'],
    disallowNullValues: const ['items', 'total', 'offset', 'limit'],
  );
  return AdCampaignPage(
    items: (json['items'] as List<dynamic>)
        .map((e) => AdCampaignView.fromJson(e as Map<String, dynamic>))
        .toList(),
    total: AdCampaignPage._read_total(json['total']),
    offset: AdCampaignPage._read_offset(json['offset']),
    limit: AdCampaignPage._read_limit(json['limit']),
    additionalProperties:
        AdCampaignPage._extras(json, 'additionalProperties') == null
        ? const {}
        : AdCampaignPage._readExtras(
            AdCampaignPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdCampaignPageToJson(AdCampaignPage instance) =>
    <String, dynamic>{
      'items': instance.items.map((e) => e.toJson()).toList(),
      'total': ?AdCampaignPage._write_total(instance.total),
      'offset': ?AdCampaignPage._write_offset(instance.offset),
      'limit': ?AdCampaignPage._write_limit(instance.limit),
    };
