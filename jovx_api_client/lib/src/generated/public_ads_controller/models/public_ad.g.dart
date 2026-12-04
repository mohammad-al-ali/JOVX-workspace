// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_ad.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicAd _$PublicAdFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'placement',
      'title',
      'imageUrl',
      'destinationType',
    ],
    disallowNullValues: const [
      'id',
      'placement',
      'title',
      'imageUrl',
      'destinationType',
    ],
  );
  return PublicAd(
    id: json['id'] as String,
    placement: PublicAd._read_placement(json['placement']),
    title: json['title'] as String,
    subtitle: json['subtitle'] as String?,
    imageUrl: json['imageUrl'] as String,
    destinationType: PublicAd._read_destinationType(json['destinationType']),
    destinationId: json['destinationId'] as String?,
    storeId: json['storeId'] as String?,
    additionalProperties: PublicAd._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicAd._readExtras(PublicAd._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$PublicAdToJson(PublicAd instance) => <String, dynamic>{
  'id': instance.id,
  'placement': ?PublicAd._write_placement(instance.placement),
  'title': instance.title,
  'subtitle': ?instance.subtitle,
  'imageUrl': instance.imageUrl,
  'destinationType': ?PublicAd._write_destinationType(instance.destinationType),
  'destinationId': ?instance.destinationId,
  'storeId': ?instance.storeId,
};
