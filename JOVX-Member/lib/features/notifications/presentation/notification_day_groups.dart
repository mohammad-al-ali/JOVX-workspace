import '../domain/notification_models.dart';

/// The day headers of the inbox, newest first.
enum NotificationDay { today, yesterday, thisWeek, older }

/// The notifications under one day header, in the order they came.
class NotificationDayGroup {
  final NotificationDay day;
  final List<JovxNotificationItem> items;

  const NotificationDayGroup(this.day, this.items);
}

/// Where a notification created at [createdAt] sits at [now], by the device's
/// calendar: today; yesterday; earlier in the current week (Saturday to Friday,
/// as everywhere in the app); older. A notification with no date, or from
/// before this week, is older. One from the future (a clock that is off) is today.
NotificationDay notificationDayOf(DateTime? createdAt, DateTime now) {
  if (createdAt == null) return NotificationDay.older;
  final local = createdAt.toLocal();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  if (!day.isBefore(today)) return NotificationDay.today;
  if (!day.isBefore(DateTime(today.year, today.month, today.day - 1))) return NotificationDay.yesterday;
  // The most recent Saturday on or before today.
  final sinceSaturday = (today.weekday - DateTime.saturday + 7) % 7;
  final weekStart = DateTime(today.year, today.month, today.day - sinceSaturday);
  if (!day.isBefore(weekStart)) return NotificationDay.thisWeek;
  return NotificationDay.older;
}

/// Groups [items] under their day headers at [now]. Headers come in a fixed
/// order and an empty one is left out; inside a header the items keep their order.
List<NotificationDayGroup> groupNotificationsByDay(List<JovxNotificationItem> items, DateTime now) {
  final byDay = {for (final day in NotificationDay.values) day: <JovxNotificationItem>[]};
  for (final item in items) {
    byDay[notificationDayOf(item.createdAt, now)]!.add(item);
  }
  return [
    for (final day in NotificationDay.values)
      if (byDay[day]!.isNotEmpty) NotificationDayGroup(day, byDay[day]!),
  ];
}
