// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_ad_campaign_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateAdCampaignRequest _$UpdateAdCampaignRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'title',
      'destinationType',
      'placements',
      'startsAt',
      'endsAt',
      'priority',
    ],
    disallowNullValues: const [
      'title',
      'subtitle',
      'destinationType',
      'destinationId',
      'placements',
      'startsAt',
      'endsAt',
      'priority',
    ],
  );
  return UpdateAdCampaignRequest(
    title: json['title'] as String,
    subtitle: json['subtitle'] as String?,
    destinationType: UpdateAdCampaignRequest._read_destinationType(
      json['destinationType'],
    ),
    destinationId: json['destinationId'] as String?,
    placements: (json['placements'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    startsAt: UpdateAdCampaignRequest._read_startsAt(json['startsAt']),
    endsAt: UpdateAdCampaignRequest._read_endsAt(json['endsAt']),
    priority: UpdateAdCampaignRequest._read_priority(json['priority']),
    additionalProperties:
        UpdateAdCampaignRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : UpdateAdCampaignRequest._readExtras(
            UpdateAdCampaignRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateAdCampaignRequestToJson(
  UpdateAdCampaignRequest instance,
) => <String, dynamic>{
  'title': instance.title,
  'subtitle': ?instance.subtitle,
  'destinationType': ?UpdateAdCampaignRequest._write_destinationType(
    instance.destinationType,
  ),
  'destinationId': ?instance.destinationId,
  'placements': instance.placements,
  'startsAt': ?UpdateAdCampaignRequest._write_startsAt(instance.startsAt),
  'endsAt': ?UpdateAdCampaignRequest._write_endsAt(instance.endsAt),
  'priority': ?UpdateAdCampaignRequest._write_priority(instance.priority),
};
