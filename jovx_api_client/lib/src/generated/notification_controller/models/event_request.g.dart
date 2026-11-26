// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EventRequest _$EventRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['eventType'],
    disallowNullValues: const ['eventType'],
  );
  return EventRequest(
    eventType: EventRequest._read_eventType(json['eventType']),
    metadata: json['metadata'] as Map<String, dynamic>?,
    additionalProperties:
        EventRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : EventRequest._readExtras(
            EventRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EventRequestToJson(EventRequest instance) =>
    <String, dynamic>{
      'eventType': ?EventRequest._write_eventType(instance.eventType),
      'metadata': ?instance.metadata,
    };
