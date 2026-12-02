// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'featured_partner_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FeaturedPartnerList _$FeaturedPartnerListFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['items']);
  return FeaturedPartnerList(
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => FeaturedPartnerItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        FeaturedPartnerList._extras(json, 'additionalProperties') == null
        ? const {}
        : FeaturedPartnerList._readExtras(
            FeaturedPartnerList._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FeaturedPartnerListToJson(
  FeaturedPartnerList instance,
) => <String, dynamic>{
  'items': ?instance.items?.map((e) => e.toJson()).toList(),
};
