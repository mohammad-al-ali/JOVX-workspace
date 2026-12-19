import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_models.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notification_day_groups.dart';

JovxNotificationItem _item(String id, DateTime? createdAt) => JovxNotificationItem(
      id: id,
      source: 'jovx',
      kind: 'general',
      category: 'general',
      title: id,
      body: '',
      imageUrl: '',
      createdAt: createdAt,
      readAt: null,
      unread: false,
      route: '',
      actionType: '',
      actionValue: '',
      priority: 'normal',
      campaignId: '',
      ticketId: '',
      subject: '',
      productCode: '',
      productName: '',
    );

void main() {
  // Wednesday 2026-12-16 15:00. The week runs Saturday to Friday, so it began
  // on Saturday 2026-12-12.
  final now = DateTime(2026, 12, 16, 15);

  NotificationDay at(DateTime? date) => notificationDayOf(date, now);

  test('today runs from midnight, and a later time is still today', () {
    expect(at(DateTime(2026, 12, 16)), NotificationDay.today);
    expect(at(DateTime(2026, 12, 16, 14, 59)), NotificationDay.today);
    expect(at(DateTime(2026, 12, 17, 9)), NotificationDay.today, reason: 'a clock that is off');
  });

  test('yesterday is the whole previous day', () {
    expect(at(DateTime(2026, 12, 15, 23, 59, 59)), NotificationDay.yesterday);
    expect(at(DateTime(2026, 12, 15)), NotificationDay.yesterday);
  });

  test('this week reaches back to Saturday', () {
    expect(at(DateTime(2026, 12, 14, 23, 59)), NotificationDay.thisWeek);
    expect(at(DateTime(2026, 12, 12)), NotificationDay.thisWeek);
    expect(at(DateTime(2026, 12, 11, 23, 59)), NotificationDay.older);
  });

  test('yesterday stays yesterday on a Saturday, when it was the last week', () {
    final saturday = DateTime(2026, 12, 19, 8);
    expect(notificationDayOf(DateTime(2026, 12, 18, 20), saturday), NotificationDay.yesterday);
    expect(notificationDayOf(DateTime(2026, 12, 17, 20), saturday), NotificationDay.older);
  });

  test('a notification with no date is older', () {
    expect(at(null), NotificationDay.older);
  });

  test('the groups come in a fixed order, keep their items in order and skip empty days', () {
    final groups = groupNotificationsByDay([
      _item('a', DateTime(2026, 12, 16, 10)),
      _item('b', DateTime(2026, 12, 16, 9)),
      _item('c', DateTime(2026, 12, 13)),
      _item('d', DateTime(2026, 12, 1)),
      _item('e', null),
    ], now);

    expect(groups.map((g) => g.day), [NotificationDay.today, NotificationDay.thisWeek, NotificationDay.older]);
    expect(groups[0].items.map((i) => i.id), ['a', 'b']);
    expect(groups[1].items.map((i) => i.id), ['c']);
    expect(groups[2].items.map((i) => i.id), ['d', 'e']);
  });

  test('no notifications make no groups', () {
    expect(groupNotificationsByDay(const [], now), isEmpty);
  });
}
