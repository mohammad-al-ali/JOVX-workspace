// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_campaign_stats.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdCampaignStats _$AdCampaignStatsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'campaignId',
      'from',
      'to',
      'views',
      'clicks',
      'placements',
      'days',
    ],
    disallowNullValues: const [
      'campaignId',
      'from',
      'to',
      'views',
      'clicks',
      'placements',
      'days',
    ],
  );
  return AdCampaignStats(
    campaignId: json['campaignId'] as String,
    from: json['from'] as String,
    to: json['to'] as String,
    views: AdCampaignStats._read_views(json['views']),
    clicks: AdCampaignStats._read_clicks(json['clicks']),
    placements: (json['placements'] as List<dynamic>)
        .map((e) => AdPlacementCount.fromJson(e as Map<String, dynamic>))
        .toList(),
    days: (json['days'] as List<dynamic>)
        .map((e) => AdDayCount.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        AdCampaignStats._extras(json, 'additionalProperties') == null
        ? const {}
        : AdCampaignStats._readExtras(
            AdCampaignStats._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdCampaignStatsToJson(AdCampaignStats instance) =>
    <String, dynamic>{
      'campaignId': instance.campaignId,
      'from': instance.from,
      'to': instance.to,
      'views': ?AdCampaignStats._write_views(instance.views),
      'clicks': ?AdCampaignStats._write_clicks(instance.clicks),
      'placements': instance.placements.map((e) => e.toJson()).toList(),
      'days': instance.days.map((e) => e.toJson()).toList(),
    };
