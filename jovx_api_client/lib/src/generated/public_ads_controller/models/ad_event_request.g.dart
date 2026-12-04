// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ad_event_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdEventRequest _$AdEventRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['eventId', 'campaignId', 'placement', 'type'],
    disallowNullValues: const ['eventId', 'campaignId', 'placement', 'type'],
  );
  return AdEventRequest(
    eventId: json['eventId'] as String,
    campaignId: json['campaignId'] as String,
    placement: AdEventRequest._read_placement(json['placement']),
    type: AdEventRequest._read_type(json['type']),
    additionalProperties:
        AdEventRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : AdEventRequest._readExtras(
            AdEventRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdEventRequestToJson(AdEventRequest instance) =>
    <String, dynamic>{
      'eventId': instance.eventId,
      'campaignId': instance.campaignId,
      'placement': ?AdEventRequest._write_placement(instance.placement),
      'type': ?AdEventRequest._write_type(instance.type),
    };
