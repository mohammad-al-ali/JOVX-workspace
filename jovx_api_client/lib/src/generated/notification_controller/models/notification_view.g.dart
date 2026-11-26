// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationView _$NotificationViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'kind',
      'title',
      'body',
      'data',
      'createdAt',
      'read',
      'category',
      'actionType',
      'actionValue',
      'priority',
    ],
    disallowNullValues: const [
      'id',
      'kind',
      'title',
      'body',
      'data',
      'createdAt',
      'read',
      'category',
      'actionType',
      'actionValue',
      'priority',
    ],
  );
  return NotificationView(
    id: json['id'] as String,
    kind: json['kind'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    data: Map<String, String>.from(json['data'] as Map),
    createdAt: NotificationView._read_createdAt(json['createdAt']),
    read: json['read'] as bool,
    category: NotificationView._read_category(json['category']),
    actionType: json['actionType'] as String,
    actionValue: json['actionValue'] as String,
    priority: NotificationView._read_priority(json['priority']),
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
      'id': instance.id,
      'kind': instance.kind,
      'title': instance.title,
      'body': instance.body,
      'data': instance.data,
      'createdAt': ?NotificationView._write_createdAt(instance.createdAt),
      'read': instance.read,
      'category': ?NotificationView._write_category(instance.category),
      'actionType': instance.actionType,
      'actionValue': instance.actionValue,
      'priority': ?NotificationView._write_priority(instance.priority),
    };
