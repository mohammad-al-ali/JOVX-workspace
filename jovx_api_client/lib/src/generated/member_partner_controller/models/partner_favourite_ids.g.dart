// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_favourite_ids.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerFavouriteIds _$PartnerFavouriteIdsFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['partnerIds']);
  return PartnerFavouriteIds(
    partnerIds: (json['partnerIds'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    additionalProperties:
        PartnerFavouriteIds._extras(json, 'additionalProperties') == null
        ? const {}
        : PartnerFavouriteIds._readExtras(
            PartnerFavouriteIds._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PartnerFavouriteIdsToJson(
  PartnerFavouriteIds instance,
) => <String, dynamic>{'partnerIds': ?instance.partnerIds};
