// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_ad_campaign_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateAdCampaignRequest _$CreateAdCampaignRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'requestId',
      'title',
      'destinationType',
      'placements',
      'startsAt',
      'endsAt',
      'priority',
    ],
    disallowNullValues: const [
      'requestId',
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
  return CreateAdCampaignRequest(
    requestId: json['requestId'] as String,
    title: json['title'] as String,
    subtitle: json['subtitle'] as String?,
    destinationType: CreateAdCampaignRequest._read_destinationType(
      json['destinationType'],
    ),
    destinationId: json['destinationId'] as String?,
    placements: (json['placements'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    startsAt: CreateAdCampaignRequest._read_startsAt(json['startsAt']),
    endsAt: CreateAdCampaignRequest._read_endsAt(json['endsAt']),
    priority: CreateAdCampaignRequest._read_priority(json['priority']),
    additionalProperties:
        CreateAdCampaignRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateAdCampaignRequest._readExtras(
            CreateAdCampaignRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateAdCampaignRequestToJson(
  CreateAdCampaignRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'title': instance.title,
  'subtitle': ?instance.subtitle,
  'destinationType': ?CreateAdCampaignRequest._write_destinationType(
    instance.destinationType,
  ),
  'destinationId': ?instance.destinationId,
  'placements': instance.placements,
  'startsAt': ?CreateAdCampaignRequest._write_startsAt(instance.startsAt),
  'endsAt': ?CreateAdCampaignRequest._write_endsAt(instance.endsAt),
  'priority': ?CreateAdCampaignRequest._write_priority(instance.priority),
};
