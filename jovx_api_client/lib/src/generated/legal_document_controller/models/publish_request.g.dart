// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'publish_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublishRequest _$PublishRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['locale', 'title', 'body', 'expectedVersion'],
    disallowNullValues: const ['locale', 'title', 'body', 'expectedVersion'],
  );
  return PublishRequest(
    locale: json['locale'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    expectedVersion: PublishRequest._read_expectedVersion(
      json['expectedVersion'],
    ),
    additionalProperties:
        PublishRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PublishRequest._readExtras(
            PublishRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublishRequestToJson(PublishRequest instance) =>
    <String, dynamic>{
      'locale': instance.locale,
      'title': instance.title,
      'body': instance.body,
      'expectedVersion': ?PublishRequest._write_expectedVersion(
        instance.expectedVersion,
      ),
    };
