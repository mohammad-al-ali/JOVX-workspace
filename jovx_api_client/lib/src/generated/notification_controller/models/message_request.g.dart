// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessageRequest _$MessageRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'title', 'body'],
    disallowNullValues: const ['requestId', 'partnerId', 'title', 'body'],
  );
  return MessageRequest(
    requestId: json['requestId'] as String,
    partnerId: json['partnerId'] as String?,
    title: json['title'] as String,
    body: json['body'] as String,
    additionalProperties:
        MessageRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : MessageRequest._readExtras(
            MessageRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessageRequestToJson(MessageRequest instance) =>
    <String, dynamic>{
      'requestId': instance.requestId,
      'partnerId': ?instance.partnerId,
      'title': instance.title,
      'body': instance.body,
    };
