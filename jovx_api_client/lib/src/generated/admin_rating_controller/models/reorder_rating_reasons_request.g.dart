// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reorder_rating_reasons_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReorderRatingReasonsRequest _$ReorderRatingReasonsRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['ids'],
    disallowNullValues: const ['ids'],
  );
  return ReorderRatingReasonsRequest(
    ids: (json['ids'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties:
        ReorderRatingReasonsRequest._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : ReorderRatingReasonsRequest._readExtras(
            ReorderRatingReasonsRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReorderRatingReasonsRequestToJson(
  ReorderRatingReasonsRequest instance,
) => <String, dynamic>{'ids': instance.ids};
