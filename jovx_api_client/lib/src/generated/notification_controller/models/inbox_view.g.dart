// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inbox_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InboxView _$InboxViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['unread', 'items']);
  return InboxView(
    unread: InboxView._read_unread(json['unread']),
    items: (json['items'] as List<dynamic>?)
        ?.map((e) => NotificationView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        InboxView._extras(json, 'additionalProperties') == null
        ? const {}
        : InboxView._readExtras(
            InboxView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$InboxViewToJson(InboxView instance) => <String, dynamic>{
  'unread': ?InboxView._write_unread(instance.unread),
  'items': ?instance.items?.map((e) => e.toJson()).toList(),
};
