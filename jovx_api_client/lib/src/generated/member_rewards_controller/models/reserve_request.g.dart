// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reserve_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReserveRequest _$ReserveRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'productId'],
    disallowNullValues: const ['requestId', 'productId'],
  );
  return ReserveRequest(
    requestId: json['requestId'] as String,
    productId: json['productId'] as String,
    additionalProperties:
        ReserveRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ReserveRequest._readExtras(
            ReserveRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReserveRequestToJson(ReserveRequest instance) =>
    <String, dynamic>{
      'requestId': instance.requestId,
      'productId': instance.productId,
    };
