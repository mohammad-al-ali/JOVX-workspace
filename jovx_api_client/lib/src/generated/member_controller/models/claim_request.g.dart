// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'claim_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ClaimRequest _$ClaimRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['cardCode', 'phone', 'pin'],
    disallowNullValues: const ['cardCode', 'phone', 'pin'],
  );
  return ClaimRequest(
    cardCode: json['cardCode'] as String,
    phone: json['phone'] as String,
    pin: json['pin'] as String,
    additionalProperties:
        ClaimRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ClaimRequest._readExtras(
            ClaimRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ClaimRequestToJson(ClaimRequest instance) =>
    <String, dynamic>{
      'cardCode': instance.cardCode,
      'phone': instance.phone,
      'pin': instance.pin,
    };
