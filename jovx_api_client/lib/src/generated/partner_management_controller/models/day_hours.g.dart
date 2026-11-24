// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_hours.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DayHours _$DayHoursFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['weekday'],
    disallowNullValues: const ['weekday', 'closed', 'opensAt', 'closesAt'],
  );
  return DayHours(
    weekday: DayHours._read_weekday(json['weekday']),
    closed: json['closed'] as bool?,
    opensAt: json['opensAt'] as String?,
    closesAt: json['closesAt'] as String?,
    additionalProperties: DayHours._extras(json, 'additionalProperties') == null
        ? const {}
        : DayHours._readExtras(DayHours._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$DayHoursToJson(DayHours instance) => <String, dynamic>{
  'weekday': ?DayHours._write_weekday(instance.weekday),
  'closed': ?instance.closed,
  'opensAt': ?instance.opensAt,
  'closesAt': ?instance.closesAt,
};
