// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event_counts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EventCounts _$EventCountsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['opened', 'clicked', 'destinationOpened'],
    disallowNullValues: const ['opened', 'clicked', 'destinationOpened'],
  );
  return EventCounts(
    opened: EventCounts._read_opened(json['opened']),
    clicked: EventCounts._read_clicked(json['clicked']),
    destinationOpened: EventCounts._read_destinationOpened(
      json['destinationOpened'],
    ),
    additionalProperties:
        EventCounts._extras(json, 'additionalProperties') == null
        ? const {}
        : EventCounts._readExtras(
            EventCounts._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$EventCountsToJson(EventCounts instance) =>
    <String, dynamic>{
      'opened': ?EventCounts._write_opened(instance.opened),
      'clicked': ?EventCounts._write_clicked(instance.clicked),
      'destinationOpened': ?EventCounts._write_destinationOpened(
        instance.destinationOpened,
      ),
    };
