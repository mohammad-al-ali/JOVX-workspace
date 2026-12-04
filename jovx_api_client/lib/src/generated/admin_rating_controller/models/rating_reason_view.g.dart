// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rating_reason_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RatingReasonView _$RatingReasonViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'label', 'active', 'sortOrder'],
    disallowNullValues: const ['id', 'label', 'active', 'sortOrder'],
  );
  return RatingReasonView(
    id: json['id'] as String,
    label: json['label'] as String,
    active: json['active'] as bool,
    sortOrder: RatingReasonView._read_sortOrder(json['sortOrder']),
    additionalProperties:
        RatingReasonView._extras(json, 'additionalProperties') == null
        ? const {}
        : RatingReasonView._readExtras(
            RatingReasonView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RatingReasonViewToJson(RatingReasonView instance) =>
    <String, dynamic>{
      'id': instance.id,
      'label': instance.label,
      'active': instance.active,
      'sortOrder': ?RatingReasonView._write_sortOrder(instance.sortOrder),
    };
