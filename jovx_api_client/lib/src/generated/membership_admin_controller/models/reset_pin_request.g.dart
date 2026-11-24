// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reset_pin_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ResetPinRequest _$ResetPinRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['pin'],
    disallowNullValues: const ['pin'],
  );
  return ResetPinRequest(
    pin: json['pin'] as String,
    additionalProperties:
        ResetPinRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ResetPinRequest._readExtras(
            ResetPinRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ResetPinRequestToJson(ResetPinRequest instance) =>
    <String, dynamic>{'pin': instance.pin};
