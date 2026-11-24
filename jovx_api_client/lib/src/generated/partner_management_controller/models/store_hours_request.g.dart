// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_hours_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreHoursRequest _$StoreHoursRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['days'],
    disallowNullValues: const ['days'],
  );
  return StoreHoursRequest(
    days: (json['days'] as List<dynamic>)
        .map((e) => DayHours.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        StoreHoursRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreHoursRequest._readExtras(
            StoreHoursRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreHoursRequestToJson(StoreHoursRequest instance) =>
    <String, dynamic>{'days': instance.days.map((e) => e.toJson()).toList()};
