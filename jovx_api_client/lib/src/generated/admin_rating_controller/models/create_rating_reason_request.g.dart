// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_rating_reason_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateRatingReasonRequest _$CreateRatingReasonRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['label'],
    disallowNullValues: const ['label'],
  );
  return CreateRatingReasonRequest(
    label: json['label'] as String,
    sortOrder: CreateRatingReasonRequest._read_sortOrder(json['sortOrder']),
    additionalProperties:
        CreateRatingReasonRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateRatingReasonRequest._readExtras(
            CreateRatingReasonRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateRatingReasonRequestToJson(
  CreateRatingReasonRequest instance,
) => <String, dynamic>{
  'label': instance.label,
  'sortOrder': ?CreateRatingReasonRequest._write_sortOrder(instance.sortOrder),
};
