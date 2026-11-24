// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sent_message_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SentMessageView _$SentMessageViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'audience',
      'partnerId',
      'title',
      'body',
      'recipients',
      'createdAt',
    ],
  );
  return SentMessageView(
    id: json['id'] as String?,
    audience: SentMessageView._read_audience(json['audience']),
    partnerId: json['partnerId'] as String?,
    title: json['title'] as String?,
    body: json['body'] as String?,
    recipients: SentMessageView._read_recipients(json['recipients']),
    createdAt: SentMessageView._read_createdAt(json['createdAt']),
    additionalProperties:
        SentMessageView._extras(json, 'additionalProperties') == null
        ? const {}
        : SentMessageView._readExtras(
            SentMessageView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SentMessageViewToJson(SentMessageView instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'audience': ?SentMessageView._write_audience(instance.audience),
      'partnerId': ?instance.partnerId,
      'title': ?instance.title,
      'body': ?instance.body,
      'recipients': ?SentMessageView._write_recipients(instance.recipients),
      'createdAt': ?SentMessageView._write_createdAt(instance.createdAt),
    };
