// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_ticket_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SupportTicketView _$SupportTicketViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'subject',
      'status',
      'createdAt',
      'updatedAt',
      'lastMessageAt',
      'closedAt',
    ],
    disallowNullValues: const [
      'id',
      'subject',
      'status',
      'createdAt',
      'updatedAt',
      'lastMessageAt',
    ],
  );
  return SupportTicketView(
    id: json['id'] as String,
    subject: json['subject'] as String,
    status: SupportTicketView._read_status(json['status']),
    createdAt: SupportTicketView._read_createdAt(json['createdAt']),
    updatedAt: SupportTicketView._read_updatedAt(json['updatedAt']),
    lastMessageAt: SupportTicketView._read_lastMessageAt(json['lastMessageAt']),
    closedAt: SupportTicketView._read_closedAt(json['closedAt']),
    additionalProperties:
        SupportTicketView._extras(json, 'additionalProperties') == null
        ? const {}
        : SupportTicketView._readExtras(
            SupportTicketView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SupportTicketViewToJson(SupportTicketView instance) =>
    <String, dynamic>{
      'id': instance.id,
      'subject': instance.subject,
      'status': ?SupportTicketView._write_status(instance.status),
      'createdAt': ?SupportTicketView._write_createdAt(instance.createdAt),
      'updatedAt': ?SupportTicketView._write_updatedAt(instance.updatedAt),
      'lastMessageAt': ?SupportTicketView._write_lastMessageAt(
        instance.lastMessageAt,
      ),
      'closedAt': SupportTicketView._write_closedAt(instance.closedAt),
    };
