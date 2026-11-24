// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_hours.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreHours _$StoreHoursFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const ['weekday', 'closed', 'opensAt', 'closesAt'],
  );
  return StoreHours(
    weekday: StoreHours._read_weekday(json['weekday']),
    closed: json['closed'] as bool?,
    opensAt: json['opensAt'] as String?,
    closesAt: json['closesAt'] as String?,
    additionalProperties:
        StoreHours._extras(json, 'additionalProperties') == null
        ? const {}
        : StoreHours._readExtras(
            StoreHours._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$StoreHoursToJson(StoreHours instance) =>
    <String, dynamic>{
      'weekday': ?StoreHours._write_weekday(instance.weekday),
      'closed': ?instance.closed,
      'opensAt': ?instance.opensAt,
      'closesAt': ?instance.closesAt,
    };
