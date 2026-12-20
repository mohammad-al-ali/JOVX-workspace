// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_reservation_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminReservationPage _$AdminReservationPageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['items', 'total', 'offset', 'limit'],
    disallowNullValues: const ['items', 'total', 'offset', 'limit'],
  );
  return AdminReservationPage(
    items: (json['items'] as List<dynamic>)
        .map((e) => AdminReservationView.fromJson(e as Map<String, dynamic>))
        .toList(),
    total: AdminReservationPage._read_total(json['total']),
    offset: AdminReservationPage._read_offset(json['offset']),
    limit: AdminReservationPage._read_limit(json['limit']),
    additionalProperties:
        AdminReservationPage._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminReservationPage._readExtras(
            AdminReservationPage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminReservationPageToJson(
  AdminReservationPage instance,
) => <String, dynamic>{
  'items': instance.items.map((e) => e.toJson()).toList(),
  'total': ?AdminReservationPage._write_total(instance.total),
  'offset': ?AdminReservationPage._write_offset(instance.offset),
  'limit': ?AdminReservationPage._write_limit(instance.limit),
};
