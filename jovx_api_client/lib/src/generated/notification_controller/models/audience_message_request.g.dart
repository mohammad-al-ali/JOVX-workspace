// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audience_message_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AudienceMessageRequest _$AudienceMessageRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'audience', 'title', 'body'],
    disallowNullValues: const [
      'requestId',
      'audience',
      'partnerId',
      'title',
      'body',
    ],
  );
  return AudienceMessageRequest(
    requestId: json['requestId'] as String,
    audience: AudienceMessageRequest._read_audience(json['audience']),
    partnerId: json['partnerId'] as String?,
    title: json['title'] as String,
    body: json['body'] as String,
    additionalProperties:
        AudienceMessageRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : AudienceMessageRequest._readExtras(
            AudienceMessageRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AudienceMessageRequestToJson(
  AudienceMessageRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'audience': ?AudienceMessageRequest._write_audience(instance.audience),
  'partnerId': ?instance.partnerId,
  'title': instance.title,
  'body': instance.body,
};
