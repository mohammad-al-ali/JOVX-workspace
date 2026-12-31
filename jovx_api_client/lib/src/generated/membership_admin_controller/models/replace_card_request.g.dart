// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'replace_card_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReplaceCardRequest _$ReplaceCardRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['cardCode'],
    disallowNullValues: const ['cardCode', 'recoveryCode'],
  );
  return ReplaceCardRequest(
    cardCode: json['cardCode'] as String,
    recoveryCode: json['recoveryCode'] as String?,
    additionalProperties:
        ReplaceCardRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ReplaceCardRequest._readExtras(
            ReplaceCardRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReplaceCardRequestToJson(ReplaceCardRequest instance) =>
    <String, dynamic>{
      'cardCode': instance.cardCode,
      'recoveryCode': ?instance.recoveryCode,
    };
