// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_support_post_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminSupportPostView _$AdminSupportPostViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['ticket', 'message'],
    disallowNullValues: const ['ticket', 'message'],
  );
  return AdminSupportPostView(
    ticket: AdminSupportTicketView.fromJson(
      json['ticket'] as Map<String, dynamic>,
    ),
    message: SupportMessageView.fromJson(
      json['message'] as Map<String, dynamic>,
    ),
    additionalProperties:
        AdminSupportPostView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminSupportPostView._readExtras(
            AdminSupportPostView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminSupportPostViewToJson(
  AdminSupportPostView instance,
) => <String, dynamic>{
  'ticket': instance.ticket.toJson(),
  'message': instance.message.toJson(),
};
