// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_reservation_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminReservationView _$AdminReservationViewFromJson(Map<String, dynamic> json) {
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
      'memberAccountId',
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
      'memberAccountId',
      'deliveryMethod',
    ],
  );
  return AdminReservationView(
    id: json['id'] as String,
    status: AdminReservationView._read_status(json['status']),
    productId: json['productId'] as String,
    productName: json['productName'] as String,
    pointsPaid: AdminReservationView._read_pointsPaid(json['pointsPaid']),
    pickupPlace: json['pickupPlace'] as String,
    reservedAt: AdminReservationView._read_reservedAt(json['reservedAt']),
    lastDay: json['lastDay'] as String,
    expiresAt: AdminReservationView._read_expiresAt(json['expiresAt']),
    memberAccountId: json['memberAccountId'] as String,
    memberNumber: json['memberNumber'] as String?,
    memberName: json['memberName'] as String?,
    deliveredAt: AdminReservationView._read_deliveredAt(json['deliveredAt']),
    deliveredById: json['deliveredById'] as String?,
    deliveredByName: json['deliveredByName'] as String?,
    deliveryMethod: AdminReservationView._read_deliveryMethod(
      json['deliveryMethod'],
    ),
    expiredAt: AdminReservationView._read_expiredAt(json['expiredAt']),
    cancelledAt: AdminReservationView._read_cancelledAt(json['cancelledAt']),
    cancelledById: json['cancelledById'] as String?,
    cancelledByName: json['cancelledByName'] as String?,
    cancelReason: json['cancelReason'] as String?,
    additionalProperties:
        AdminReservationView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminReservationView._readExtras(
            AdminReservationView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminReservationViewToJson(
  AdminReservationView instance,
) => <String, dynamic>{
  'id': instance.id,
  'status': ?AdminReservationView._write_status(instance.status),
  'productId': instance.productId,
  'productName': instance.productName,
  'pointsPaid': ?AdminReservationView._write_pointsPaid(instance.pointsPaid),
  'pickupPlace': instance.pickupPlace,
  'reservedAt': ?AdminReservationView._write_reservedAt(instance.reservedAt),
  'lastDay': instance.lastDay,
  'expiresAt': ?AdminReservationView._write_expiresAt(instance.expiresAt),
  'memberAccountId': instance.memberAccountId,
  'memberNumber': ?instance.memberNumber,
  'memberName': ?instance.memberName,
  'deliveredAt': ?AdminReservationView._write_deliveredAt(instance.deliveredAt),
  'deliveredById': ?instance.deliveredById,
  'deliveredByName': ?instance.deliveredByName,
  'deliveryMethod': ?AdminReservationView._write_deliveryMethod(
    instance.deliveryMethod,
  ),
  'expiredAt': ?AdminReservationView._write_expiredAt(instance.expiredAt),
  'cancelledAt': ?AdminReservationView._write_cancelledAt(instance.cancelledAt),
  'cancelledById': ?instance.cancelledById,
  'cancelledByName': ?instance.cancelledByName,
  'cancelReason': ?instance.cancelReason,
};
