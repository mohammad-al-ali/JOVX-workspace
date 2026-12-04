// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_rating_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberRatingView _$MemberRatingViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'partnerId',
      'stars',
      'reasonId',
      'reasonLabel',
      'hidden',
      'createdAt',
      'updatedAt',
    ],
    disallowNullValues: const [
      'partnerId',
      'stars',
      'hidden',
      'createdAt',
      'updatedAt',
    ],
  );
  return MemberRatingView(
    partnerId: json['partnerId'] as String,
    stars: MemberRatingView._read_stars(json['stars']),
    reasonId: json['reasonId'] as String?,
    reasonLabel: json['reasonLabel'] as String?,
    hidden: json['hidden'] as bool,
    createdAt: MemberRatingView._read_createdAt(json['createdAt']),
    updatedAt: MemberRatingView._read_updatedAt(json['updatedAt']),
    additionalProperties:
        MemberRatingView._extras(json, 'additionalProperties') == null
        ? const {}
        : MemberRatingView._readExtras(
            MemberRatingView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemberRatingViewToJson(MemberRatingView instance) =>
    <String, dynamic>{
      'partnerId': instance.partnerId,
      'stars': ?MemberRatingView._write_stars(instance.stars),
      'reasonId': instance.reasonId,
      'reasonLabel': instance.reasonLabel,
      'hidden': instance.hidden,
      'createdAt': ?MemberRatingView._write_createdAt(instance.createdAt),
      'updatedAt': ?MemberRatingView._write_updatedAt(instance.updatedAt),
    };
