// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_post_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SupportPostView _$SupportPostViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['ticket', 'message'],
    disallowNullValues: const ['ticket', 'message'],
  );
  return SupportPostView(
    ticket: SupportTicketView.fromJson(json['ticket'] as Map<String, dynamic>),
    message: SupportMessageView.fromJson(
      json['message'] as Map<String, dynamic>,
    ),
    additionalProperties:
        SupportPostView._extras(json, 'additionalProperties') == null
        ? const {}
        : SupportPostView._readExtras(
            SupportPostView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SupportPostViewToJson(SupportPostView instance) =>
    <String, dynamic>{
      'ticket': instance.ticket.toJson(),
      'message': instance.message.toJson(),
    };
