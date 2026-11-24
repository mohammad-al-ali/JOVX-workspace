// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationView _$NotificationViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'kind',
      'title',
      'body',
      'data',
      'createdAt',
      'read',
    ],
  );
  return NotificationView(
    id: json['id'] as String?,
    kind: json['kind'] as String?,
    title: json['title'] as String?,
    body: json['body'] as String?,
    data: (json['data'] as Map<String, dynamic>?)?.map(
      (k, e) => MapEntry(k, e as String),
    ),
    createdAt: NotificationView._read_createdAt(json['createdAt']),
    read: json['read'] as bool?,
    additionalProperties:
        NotificationView._extras(json, 'additionalProperties') == null
        ? const {}
        : NotificationView._readExtras(
            NotificationView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$NotificationViewToJson(NotificationView instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'kind': ?instance.kind,
      'title': ?instance.title,
      'body': ?instance.body,
      'data': ?instance.data,
      'createdAt': ?NotificationView._write_createdAt(instance.createdAt),
      'read': ?instance.read,
    };
