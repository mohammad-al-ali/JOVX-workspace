// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_support_ticket_summary_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminSupportTicketSummaryView _$AdminSupportTicketSummaryViewFromJson(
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
      'memberId',
      'customerType',
    ],
    disallowNullValues: const [
      'id',
      'subject',
      'status',
      'createdAt',
      'lastMessageAt',
      'unreadCount',
      'memberId',
      'customerType',
    ],
  );
  return AdminSupportTicketSummaryView(
    id: json['id'] as String,
    subject: json['subject'] as String,
    status: AdminSupportTicketSummaryView._read_status(json['status']),
    createdAt: AdminSupportTicketSummaryView._read_createdAt(json['createdAt']),
    lastMessageAt: AdminSupportTicketSummaryView._read_lastMessageAt(
      json['lastMessageAt'],
    ),
    unreadCount: AdminSupportTicketSummaryView._read_unreadCount(
      json['unreadCount'],
    ),
    memberId: json['memberId'] as String,
    memberNumber: json['memberNumber'] as String?,
    memberName: json['memberName'] as String?,
    memberPhone: json['memberPhone'] as String?,
    customerType: AdminSupportTicketSummaryView._read_customerType(
      json['customerType'],
    ),
    additionalProperties:
        AdminSupportTicketSummaryView._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : AdminSupportTicketSummaryView._readExtras(
            AdminSupportTicketSummaryView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminSupportTicketSummaryViewToJson(
  AdminSupportTicketSummaryView instance,
) => <String, dynamic>{
  'id': instance.id,
  'subject': instance.subject,
  'status': ?AdminSupportTicketSummaryView._write_status(instance.status),
  'createdAt': ?AdminSupportTicketSummaryView._write_createdAt(
    instance.createdAt,
  ),
  'lastMessageAt': ?AdminSupportTicketSummaryView._write_lastMessageAt(
    instance.lastMessageAt,
  ),
  'unreadCount': ?AdminSupportTicketSummaryView._write_unreadCount(
    instance.unreadCount,
  ),
  'memberId': instance.memberId,
  'memberNumber': ?instance.memberNumber,
  'memberName': ?instance.memberName,
  'memberPhone': ?instance.memberPhone,
  'customerType': ?AdminSupportTicketSummaryView._write_customerType(
    instance.customerType,
  ),
};
