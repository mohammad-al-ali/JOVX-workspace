// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pickup_scan_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PickupScanView _$PickupScanViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'scanId',
      'method',
      'expiresAt',
      'member',
      'reservations',
    ],
    disallowNullValues: const [
      'scanId',
      'method',
      'expiresAt',
      'member',
      'reservations',
    ],
  );
  return PickupScanView(
    scanId: json['scanId'] as String,
    method: PickupScanView._read_method(json['method']),
    expiresAt: PickupScanView._read_expiresAt(json['expiresAt']),
    member: PickupMemberView.fromJson(json['member'] as Map<String, dynamic>),
    reservations: (json['reservations'] as List<dynamic>)
        .map((e) => PickupReservationView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PickupScanView._extras(json, 'additionalProperties') == null
        ? const {}
        : PickupScanView._readExtras(
            PickupScanView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PickupScanViewToJson(PickupScanView instance) =>
    <String, dynamic>{
      'scanId': instance.scanId,
      'method': ?PickupScanView._write_method(instance.method),
      'expiresAt': ?PickupScanView._write_expiresAt(instance.expiresAt),
      'member': instance.member.toJson(),
      'reservations': instance.reservations.map((e) => e.toJson()).toList(),
    };
