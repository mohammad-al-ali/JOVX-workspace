// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quiet_hours_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuietHoursBody _$QuietHoursBodyFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['enabled', 'start', 'end'],
    disallowNullValues: const ['enabled', 'start', 'end'],
  );
  return QuietHoursBody(
    enabled: json['enabled'] as bool,
    start: json['start'] as String,
    end: json['end'] as String,
    additionalProperties:
        QuietHoursBody._extras(json, 'additionalProperties') == null
        ? const {}
        : QuietHoursBody._readExtras(
            QuietHoursBody._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$QuietHoursBodyToJson(QuietHoursBody instance) =>
    <String, dynamic>{
      'enabled': instance.enabled,
      'start': instance.start,
      'end': instance.end,
    };
