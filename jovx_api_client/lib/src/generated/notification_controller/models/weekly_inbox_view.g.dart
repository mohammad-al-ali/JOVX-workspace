// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weekly_inbox_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WeeklyInboxView _$WeeklyInboxViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'weekStart',
      'weekEnd',
      'items',
      'hasMore',
      'nextBeforeCreatedAt',
      'nextBeforeId',
      'unread',
    ],
    disallowNullValues: const [
      'weekStart',
      'weekEnd',
      'items',
      'hasMore',
      'unread',
    ],
  );
  return WeeklyInboxView(
    weekStart: WeeklyInboxView._read_weekStart(json['weekStart']),
    weekEnd: WeeklyInboxView._read_weekEnd(json['weekEnd']),
    items: (json['items'] as List<dynamic>)
        .map((e) => NotificationView.fromJson(e as Map<String, dynamic>))
        .toList(),
    hasMore: json['hasMore'] as bool,
    nextBeforeCreatedAt: json['nextBeforeCreatedAt'] as String?,
    nextBeforeId: json['nextBeforeId'] as String?,
    unread: UnreadSummaryView.fromJson(json['unread'] as Map<String, dynamic>),
    additionalProperties:
        WeeklyInboxView._extras(json, 'additionalProperties') == null
        ? const {}
        : WeeklyInboxView._readExtras(
            WeeklyInboxView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WeeklyInboxViewToJson(WeeklyInboxView instance) =>
    <String, dynamic>{
      'weekStart': ?WeeklyInboxView._write_weekStart(instance.weekStart),
      'weekEnd': ?WeeklyInboxView._write_weekEnd(instance.weekEnd),
      'items': instance.items.map((e) => e.toJson()).toList(),
      'hasMore': instance.hasMore,
      'nextBeforeCreatedAt': instance.nextBeforeCreatedAt,
      'nextBeforeId': instance.nextBeforeId,
      'unread': instance.unread.toJson(),
    };
