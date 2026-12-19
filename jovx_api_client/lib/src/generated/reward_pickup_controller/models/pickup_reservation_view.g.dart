// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pickup_reservation_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PickupReservationView _$PickupReservationViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'productName',
      'pointsPaid',
      'pickupPlace',
      'reservedAt',
      'lastDay',
      'expiresAt',
    ],
    disallowNullValues: const [
      'id',
      'productName',
      'pointsPaid',
      'pickupPlace',
      'reservedAt',
      'lastDay',
      'expiresAt',
    ],
  );
  return PickupReservationView(
    id: json['id'] as String,
    productName: json['productName'] as String,
    pointsPaid: PickupReservationView._read_pointsPaid(json['pointsPaid']),
    pickupPlace: json['pickupPlace'] as String,
    reservedAt: PickupReservationView._read_reservedAt(json['reservedAt']),
    lastDay: json['lastDay'] as String,
    expiresAt: PickupReservationView._read_expiresAt(json['expiresAt']),
    additionalProperties:
        PickupReservationView._extras(json, 'additionalProperties') == null
        ? const {}
        : PickupReservationView._readExtras(
            PickupReservationView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PickupReservationViewToJson(
  PickupReservationView instance,
) => <String, dynamic>{
  'id': instance.id,
  'productName': instance.productName,
  'pointsPaid': ?PickupReservationView._write_pointsPaid(instance.pointsPaid),
  'pickupPlace': instance.pickupPlace,
  'reservedAt': ?PickupReservationView._write_reservedAt(instance.reservedAt),
  'lastDay': instance.lastDay,
  'expiresAt': ?PickupReservationView._write_expiresAt(instance.expiresAt),
};
