// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_support_ticket_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminSupportTicketView _$AdminSupportTicketViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'subject',
      'status',
      'createdAt',
      'updatedAt',
      'lastMessageAt',
      'memberId',
      'customerType',
    ],
    disallowNullValues: const [
      'id',
      'subject',
      'status',
      'createdAt',
      'updatedAt',
      'lastMessageAt',
      'memberId',
      'customerType',
    ],
  );
  return AdminSupportTicketView(
    id: json['id'] as String,
    subject: json['subject'] as String,
    status: AdminSupportTicketView._read_status(json['status']),
    createdAt: AdminSupportTicketView._read_createdAt(json['createdAt']),
    updatedAt: AdminSupportTicketView._read_updatedAt(json['updatedAt']),
    lastMessageAt: AdminSupportTicketView._read_lastMessageAt(
      json['lastMessageAt'],
    ),
    closedAt: AdminSupportTicketView._read_closedAt(json['closedAt']),
    memberId: json['memberId'] as String,
    memberNumber: json['memberNumber'] as String?,
    memberName: json['memberName'] as String?,
    memberPhone: json['memberPhone'] as String?,
    customerType: AdminSupportTicketView._read_customerType(
      json['customerType'],
    ),
    additionalProperties:
        AdminSupportTicketView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminSupportTicketView._readExtras(
            AdminSupportTicketView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminSupportTicketViewToJson(
  AdminSupportTicketView instance,
) => <String, dynamic>{
  'id': instance.id,
  'subject': instance.subject,
  'status': ?AdminSupportTicketView._write_status(instance.status),
  'createdAt': ?AdminSupportTicketView._write_createdAt(instance.createdAt),
  'updatedAt': ?AdminSupportTicketView._write_updatedAt(instance.updatedAt),
  'lastMessageAt': ?AdminSupportTicketView._write_lastMessageAt(
    instance.lastMessageAt,
  ),
  'closedAt': ?AdminSupportTicketView._write_closedAt(instance.closedAt),
  'memberId': instance.memberId,
  'memberNumber': ?instance.memberNumber,
  'memberName': ?instance.memberName,
  'memberPhone': ?instance.memberPhone,
  'customerType': ?AdminSupportTicketView._write_customerType(
    instance.customerType,
  ),
};
