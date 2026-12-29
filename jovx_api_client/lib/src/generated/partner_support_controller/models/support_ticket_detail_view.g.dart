// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_ticket_detail_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SupportTicketDetailView _$SupportTicketDetailViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['ticket', 'messages', 'hasMore'],
    disallowNullValues: const ['ticket', 'messages', 'hasMore'],
  );
  return SupportTicketDetailView(
    ticket: SupportTicketView.fromJson(json['ticket'] as Map<String, dynamic>),
    messages: (json['messages'] as List<dynamic>)
        .map((e) => SupportMessageView.fromJson(e as Map<String, dynamic>))
        .toList(),
    hasMore: json['hasMore'] as bool,
    additionalProperties:
        SupportTicketDetailView._extras(json, 'additionalProperties') == null
        ? const {}
        : SupportTicketDetailView._readExtras(
            SupportTicketDetailView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SupportTicketDetailViewToJson(
  SupportTicketDetailView instance,
) => <String, dynamic>{
  'ticket': instance.ticket.toJson(),
  'messages': instance.messages.map((e) => e.toJson()).toList(),
  'hasMore': instance.hasMore,
};
