// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_rating_reason_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UpdateRatingReasonRequest _$UpdateRatingReasonRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['label', 'active', 'sortOrder'],
    disallowNullValues: const ['label', 'active', 'sortOrder'],
  );
  return UpdateRatingReasonRequest(
    label: json['label'] as String,
    active: json['active'] as bool,
    sortOrder: UpdateRatingReasonRequest._read_sortOrder(json['sortOrder']),
    additionalProperties:
        UpdateRatingReasonRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : UpdateRatingReasonRequest._readExtras(
            UpdateRatingReasonRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UpdateRatingReasonRequestToJson(
  UpdateRatingReasonRequest instance,
) => <String, dynamic>{
  'label': instance.label,
  'active': instance.active,
  'sortOrder': ?UpdateRatingReasonRequest._write_sortOrder(instance.sortOrder),
};
