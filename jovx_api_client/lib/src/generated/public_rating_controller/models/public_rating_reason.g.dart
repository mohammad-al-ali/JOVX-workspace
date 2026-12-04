// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_rating_reason.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicRatingReason _$PublicRatingReasonFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'label'],
    disallowNullValues: const ['id', 'label'],
  );
  return PublicRatingReason(
    id: json['id'] as String,
    label: json['label'] as String,
    additionalProperties:
        PublicRatingReason._extras(json, 'additionalProperties') == null
        ? const {}
        : PublicRatingReason._readExtras(
            PublicRatingReason._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublicRatingReasonToJson(PublicRatingReason instance) =>
    <String, dynamic>{'id': instance.id, 'label': instance.label};
