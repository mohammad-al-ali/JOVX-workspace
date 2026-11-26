// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_message_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SupportMessageView _$SupportMessageViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'senderType',
      'body',
      'createdAt',
      'readByMemberAt',
      'readByAdminAt',
    ],
    disallowNullValues: const ['id', 'senderType', 'body', 'createdAt'],
  );
  return SupportMessageView(
    id: json['id'] as String,
    senderType: SupportMessageView._read_senderType(json['senderType']),
    body: json['body'] as String,
    createdAt: SupportMessageView._read_createdAt(json['createdAt']),
    readByMemberAt: SupportMessageView._read_readByMemberAt(
      json['readByMemberAt'],
    ),
    readByAdminAt: SupportMessageView._read_readByAdminAt(
      json['readByAdminAt'],
    ),
    additionalProperties:
        SupportMessageView._extras(json, 'additionalProperties') == null
        ? const {}
        : SupportMessageView._readExtras(
            SupportMessageView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SupportMessageViewToJson(SupportMessageView instance) =>
    <String, dynamic>{
      'id': instance.id,
      'senderType': ?SupportMessageView._write_senderType(instance.senderType),
      'body': instance.body,
      'createdAt': ?SupportMessageView._write_createdAt(instance.createdAt),
      'readByMemberAt': SupportMessageView._write_readByMemberAt(
        instance.readByMemberAt,
      ),
      'readByAdminAt': SupportMessageView._write_readByAdminAt(
        instance.readByAdminAt,
      ),
    };
