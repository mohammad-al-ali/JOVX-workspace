// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reward_reservation_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RewardReservationPage _$RewardReservationPageFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['items', 'total', 'offset', 'limit'],
    disallowNullValues: const ['items', 'total', 'offset', 'limit'],
  );
  return RewardReservationPage(
    items: (json['items'] as List<dynamic>)
        .map((e) => RewardReservationView.fromJson(e as Map<String, dynamic>))
        .toList(),
    total: RewardReservationPage._read_total(json['total']),
    offset: RewardReservationPage._read_offset(json['offset']),
    limit: RewardReservationPage._read_limit(json['limit']),
    additionalProperties:
        RewardReservationPage._extras(json, 'additionalProperties') == null
        ? const {}
        : RewardReservationPage._readExtras(
            RewardReservationPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RewardReservationPageToJson(
  RewardReservationPage instance,
) => <String, dynamic>{
  'items': instance.items.map((e) => e.toJson()).toList(),
  'total': ?RewardReservationPage._write_total(instance.total),
  'offset': ?RewardReservationPage._write_offset(instance.offset),
  'limit': ?RewardReservationPage._write_limit(instance.limit),
};
