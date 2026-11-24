// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'published_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublishedRequest _$PublishedRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['published'],
    disallowNullValues: const ['published'],
  );
  return PublishedRequest(
    published: json['published'] as bool,
    additionalProperties:
        PublishedRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PublishedRequest._readExtras(
            PublishedRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PublishedRequestToJson(PublishedRequest instance) =>
    <String, dynamic>{'published': instance.published};
