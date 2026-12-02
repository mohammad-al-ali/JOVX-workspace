// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'family_pin_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FamilyPinRequest _$FamilyPinRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['pin'],
    disallowNullValues: const ['pin'],
  );
  return FamilyPinRequest(
    pin: json['pin'] as String,
    additionalProperties:
        FamilyPinRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : FamilyPinRequest._readExtras(
            FamilyPinRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FamilyPinRequestToJson(FamilyPinRequest instance) =>
    <String, dynamic>{'pin': instance.pin};
