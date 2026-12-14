// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_state_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CardStateRequest _$CardStateRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['cardCode'],
    disallowNullValues: const ['cardCode'],
  );
  return CardStateRequest(
    cardCode: json['cardCode'] as String,
    additionalProperties:
        CardStateRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CardStateRequest._readExtras(
            CardStateRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CardStateRequestToJson(CardStateRequest instance) =>
    <String, dynamic>{'cardCode': instance.cardCode};
