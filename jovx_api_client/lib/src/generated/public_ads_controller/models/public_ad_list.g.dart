// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_ad_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicAdList _$PublicAdListFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['items'],
    disallowNullValues: const ['items'],
  );
  return PublicAdList(
    items: (json['items'] as List<dynamic>)
        .map((e) => PublicAd.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PublicAdList._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicAdList._readExtras(
            PublicAdList._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicAdListToJson(PublicAdList instance) =>
    <String, dynamic>{'items': instance.items.map((e) => e.toJson()).toList()};
