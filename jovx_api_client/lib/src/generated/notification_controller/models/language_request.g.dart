// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'language_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LanguageRequest _$LanguageRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['language'],
    disallowNullValues: const ['language'],
  );
  return LanguageRequest(
    language: json['language'] as String,
    additionalProperties:
        LanguageRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : LanguageRequest._readExtras(
            LanguageRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LanguageRequestToJson(LanguageRequest instance) =>
    <String, dynamic>{'language': instance.language};
