// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_ticket_summary_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SupportTicketSummaryView _$SupportTicketSummaryViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'subject',
      'status',
      'createdAt',
      'lastMessageAt',
      'unreadCount',
    ],
    disallowNullValues: const [
      'id',
      'subject',
      'status',
      'createdAt',
      'lastMessageAt',
      'unreadCount',
    ],
  );
  return SupportTicketSummaryView(
    id: json['id'] as String,
    subject: json['subject'] as String,
    status: SupportTicketSummaryView._read_status(json['status']),
    createdAt: SupportTicketSummaryView._read_createdAt(json['createdAt']),
    lastMessageAt: SupportTicketSummaryView._read_lastMessageAt(
      json['lastMessageAt'],
    ),
    unreadCount: SupportTicketSummaryView._read_unreadCount(
      json['unreadCount'],
    ),
    additionalProperties:
        SupportTicketSummaryView._extras(json, 'additionalProperties') == null
        ? const {}
        : SupportTicketSummaryView._readExtras(
            SupportTicketSummaryView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SupportTicketSummaryViewToJson(
  SupportTicketSummaryView instance,
) => <String, dynamic>{
  'id': instance.id,
  'subject': instance.subject,
  'status': ?SupportTicketSummaryView._write_status(instance.status),
  'createdAt': ?SupportTicketSummaryView._write_createdAt(instance.createdAt),
  'lastMessageAt': ?SupportTicketSummaryView._write_lastMessageAt(
    instance.lastMessageAt,
  ),
  'unreadCount': ?SupportTicketSummaryView._write_unreadCount(
    instance.unreadCount,
  ),
};
