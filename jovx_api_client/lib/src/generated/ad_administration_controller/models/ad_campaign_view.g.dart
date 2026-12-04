// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_campaign_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdCampaignView _$AdCampaignViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'title',
      'destinationType',
      'placements',
      'startsAt',
      'endsAt',
      'priority',
      'status',
      'inForce',
      'createdBy',
      'createdAt',
      'updatedAt',
    ],
    disallowNullValues: const [
      'id',
      'title',
      'destinationType',
      'placements',
      'startsAt',
      'endsAt',
      'priority',
      'status',
      'inForce',
      'createdBy',
      'createdAt',
      'updatedAt',
    ],
  );
  return AdCampaignView(
    id: json['id'] as String,
    title: json['title'] as String,
    subtitle: json['subtitle'] as String?,
    imageUrl: json['imageUrl'] as String?,
    destinationType: AdCampaignView._read_destinationType(
      json['destinationType'],
    ),
    destinationId: json['destinationId'] as String?,
    placements: (json['placements'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    startsAt: AdCampaignView._read_startsAt(json['startsAt']),
    endsAt: AdCampaignView._read_endsAt(json['endsAt']),
    priority: AdCampaignView._read_priority(json['priority']),
    status: AdCampaignView._read_status(json['status']),
    inForce: json['inForce'] as bool,
    createdBy: json['createdBy'] as String,
    createdAt: AdCampaignView._read_createdAt(json['createdAt']),
    updatedAt: AdCampaignView._read_updatedAt(json['updatedAt']),
    additionalProperties:
        AdCampaignView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdCampaignView._readExtras(
            AdCampaignView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdCampaignViewToJson(AdCampaignView instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'subtitle': ?instance.subtitle,
      'imageUrl': ?instance.imageUrl,
      'destinationType': ?AdCampaignView._write_destinationType(
        instance.destinationType,
      ),
      'destinationId': ?instance.destinationId,
      'placements': instance.placements,
      'startsAt': ?AdCampaignView._write_startsAt(instance.startsAt),
      'endsAt': ?AdCampaignView._write_endsAt(instance.endsAt),
      'priority': ?AdCampaignView._write_priority(instance.priority),
      'status': ?AdCampaignView._write_status(instance.status),
      'inForce': instance.inForce,
      'createdBy': instance.createdBy,
      'createdAt': ?AdCampaignView._write_createdAt(instance.createdAt),
      'updatedAt': ?AdCampaignView._write_updatedAt(instance.updatedAt),
    };
