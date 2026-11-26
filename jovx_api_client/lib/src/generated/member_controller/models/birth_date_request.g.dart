// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'birth_date_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BirthDateRequest _$BirthDateRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['birthDate']);
  return BirthDateRequest(
    birthDate: json['birthDate'] as String?,
    additionalProperties:
        BirthDateRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : BirthDateRequest._readExtras(
            BirthDateRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$BirthDateRequestToJson(BirthDateRequest instance) =>
    <String, dynamic>{'birthDate': ?instance.birthDate};
