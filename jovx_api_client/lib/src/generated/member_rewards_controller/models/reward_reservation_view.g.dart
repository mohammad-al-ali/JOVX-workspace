// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reward_reservation_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RewardReservationView _$RewardReservationViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'status',
      'productId',
      'productName',
      'pointsPaid',
      'pickupPlace',
      'reservedAt',
      'lastDay',
      'expiresAt',
    ],
    disallowNullValues: const [
      'id',
      'status',
      'productId',
      'productName',
      'pointsPaid',
      'pickupPlace',
      'reservedAt',
      'lastDay',
      'expiresAt',
    ],
  );
  return RewardReservationView(
    id: json['id'] as String,
    status: RewardReservationView._read_status(json['status']),
    productId: json['productId'] as String,
    productName: json['productName'] as String,
    imageUrl: json['imageUrl'] as String?,
    pointsPaid: RewardReservationView._read_pointsPaid(json['pointsPaid']),
    pickupPlace: json['pickupPlace'] as String,
    reservedAt: RewardReservationView._read_reservedAt(json['reservedAt']),
    lastDay: json['lastDay'] as String,
    expiresAt: RewardReservationView._read_expiresAt(json['expiresAt']),
    deliveredAt: RewardReservationView._read_deliveredAt(json['deliveredAt']),
    expiredAt: RewardReservationView._read_expiredAt(json['expiredAt']),
    cancelledAt: RewardReservationView._read_cancelledAt(json['cancelledAt']),
    cancelReason: json['cancelReason'] as String?,
    additionalProperties:
        RewardReservationView._extras(json, 'additionalProperties') == null
        ? const {}
        : RewardReservationView._readExtras(
            RewardReservationView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RewardReservationViewToJson(
  RewardReservationView instance,
) => <String, dynamic>{
  'id': instance.id,
  'status': ?RewardReservationView._write_status(instance.status),
  'productId': instance.productId,
  'productName': instance.productName,
  'imageUrl': ?instance.imageUrl,
  'pointsPaid': ?RewardReservationView._write_pointsPaid(instance.pointsPaid),
  'pickupPlace': instance.pickupPlace,
  'reservedAt': ?RewardReservationView._write_reservedAt(instance.reservedAt),
  'lastDay': instance.lastDay,
  'expiresAt': ?RewardReservationView._write_expiresAt(instance.expiresAt),
  'deliveredAt': ?RewardReservationView._write_deliveredAt(
    instance.deliveredAt,
  ),
  'expiredAt': ?RewardReservationView._write_expiredAt(instance.expiredAt),
  'cancelledAt': ?RewardReservationView._write_cancelledAt(
    instance.cancelledAt,
  ),
  'cancelReason': ?instance.cancelReason,
};
