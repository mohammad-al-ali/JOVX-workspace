// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cancel_reservation_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CancelReservationRequest _$CancelReservationRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['reason'],
    disallowNullValues: const ['reason'],
  );
  return CancelReservationRequest(
    reason: json['reason'] as String,
    additionalProperties:
        CancelReservationRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CancelReservationRequest._readExtras(
            CancelReservationRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CancelReservationRequestToJson(
  CancelReservationRequest instance,
) => <String, dynamic>{'reason': instance.reason};
