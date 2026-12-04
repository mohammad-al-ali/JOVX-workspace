// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_rating_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerRatingPage _$PartnerRatingPageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'partnerId',
      'average',
      'count',
      'distribution',
      'offset',
      'limit',
      'items',
    ],
    disallowNullValues: const [
      'partnerId',
      'count',
      'distribution',
      'offset',
      'limit',
      'items',
    ],
  );
  return PartnerRatingPage(
    partnerId: json['partnerId'] as String,
    average: json['average'] as num?,
    count: PartnerRatingPage._read_count(json['count']),
    distribution: (json['distribution'] as List<dynamic>)
        .map((e) => StarCount.fromJson(e as Map<String, dynamic>))
        .toList(),
    offset: PartnerRatingPage._read_offset(json['offset']),
    limit: PartnerRatingPage._read_limit(json['limit']),
    items: (json['items'] as List<dynamic>)
        .map((e) => PublicRatingItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PartnerRatingPage._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerRatingPage._readExtras(
            PartnerRatingPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerRatingPageToJson(PartnerRatingPage instance) =>
    <String, dynamic>{
      'partnerId': instance.partnerId,
      'average': instance.average,
      'count': ?PartnerRatingPage._write_count(instance.count),
      'distribution': instance.distribution.map((e) => e.toJson()).toList(),
      'offset': ?PartnerRatingPage._write_offset(instance.offset),
      'limit': ?PartnerRatingPage._write_limit(instance.limit),
      'items': instance.items.map((e) => e.toJson()).toList(),
    };
