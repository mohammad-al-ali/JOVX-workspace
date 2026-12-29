// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reply_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReplyRequest _$ReplyRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'body'],
    disallowNullValues: const ['requestId', 'body'],
  );
  return ReplyRequest(
    requestId: json['requestId'] as String,
    body: json['body'] as String,
    additionalProperties:
        ReplyRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : ReplyRequest._readExtras(
            ReplyRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ReplyRequestToJson(ReplyRequest instance) =>
    <String, dynamic>{'requestId': instance.requestId, 'body': instance.body};
