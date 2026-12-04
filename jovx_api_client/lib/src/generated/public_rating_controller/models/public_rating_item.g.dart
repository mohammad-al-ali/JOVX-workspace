// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_rating_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicRatingItem _$PublicRatingItemFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['memberName', 'stars', 'reasonLabel', 'updatedAt'],
    disallowNullValues: const ['memberName', 'stars', 'updatedAt'],
  );
  return PublicRatingItem(
    memberName: json['memberName'] as String,
    stars: PublicRatingItem._read_stars(json['stars']),
    reasonLabel: json['reasonLabel'] as String?,
    updatedAt: PublicRatingItem._read_updatedAt(json['updatedAt']),
    additionalProperties:
        PublicRatingItem._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicRatingItem._readExtras(
            PublicRatingItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicRatingItemToJson(PublicRatingItem instance) =>
    <String, dynamic>{
      'memberName': instance.memberName,
      'stars': ?PublicRatingItem._write_stars(instance.stars),
      'reasonLabel': instance.reasonLabel,
      'updatedAt': ?PublicRatingItem._write_updatedAt(instance.updatedAt),
    };
