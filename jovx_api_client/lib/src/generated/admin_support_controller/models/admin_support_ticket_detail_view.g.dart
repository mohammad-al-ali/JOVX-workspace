// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_support_ticket_detail_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminSupportTicketDetailView _$AdminSupportTicketDetailViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['ticket', 'messages', 'hasMore'],
    disallowNullValues: const ['ticket', 'messages', 'hasMore'],
  );
  return AdminSupportTicketDetailView(
    ticket: AdminSupportTicketView.fromJson(
      json['ticket'] as Map<String, dynamic>,
    ),
    messages: (json['messages'] as List<dynamic>)
        .map((e) => SupportMessageView.fromJson(e as Map<String, dynamic>))
        .toList(),
    hasMore: json['hasMore'] as bool,
    additionalProperties:
        AdminSupportTicketDetailView._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : AdminSupportTicketDetailView._readExtras(
            AdminSupportTicketDetailView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminSupportTicketDetailViewToJson(
  AdminSupportTicketDetailView instance,
) => <String, dynamic>{
  'ticket': instance.ticket.toJson(),
  'messages': instance.messages.map((e) => e.toJson()).toList(),
  'hasMore': instance.hasMore,
};
