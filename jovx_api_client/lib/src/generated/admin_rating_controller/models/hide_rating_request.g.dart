// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hide_rating_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HideRatingRequest _$HideRatingRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['reason'],
    disallowNullValues: const ['reason'],
  );
  return HideRatingRequest(
    reason: json['reason'] as String,
    additionalProperties:
        HideRatingRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : HideRatingRequest._readExtras(
            HideRatingRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HideRatingRequestToJson(HideRatingRequest instance) =>
    <String, dynamic>{'reason': instance.reason};
