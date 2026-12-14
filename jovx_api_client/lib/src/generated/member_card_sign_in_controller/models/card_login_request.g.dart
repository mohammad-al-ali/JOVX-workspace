// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_login_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CardLoginRequest _$CardLoginRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['cardCode', 'pin'],
    disallowNullValues: const ['cardCode', 'pin'],
  );
  return CardLoginRequest(
    cardCode: json['cardCode'] as String,
    pin: json['pin'] as String,
    additionalProperties:
        CardLoginRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CardLoginRequest._readExtras(
            CardLoginRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CardLoginRequestToJson(CardLoginRequest instance) =>
    <String, dynamic>{'cardCode': instance.cardCode, 'pin': instance.pin};
