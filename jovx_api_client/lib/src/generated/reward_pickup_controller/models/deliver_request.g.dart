// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'deliver_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliverRequest _$DeliverRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['reservationId'],
    disallowNullValues: const ['reservationId'],
  );
  return DeliverRequest(
    reservationId: json['reservationId'] as String,
    additionalProperties:
        DeliverRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : DeliverRequest._readExtras(
            DeliverRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DeliverRequestToJson(DeliverRequest instance) =>
    <String, dynamic>{'reservationId': instance.reservationId};
