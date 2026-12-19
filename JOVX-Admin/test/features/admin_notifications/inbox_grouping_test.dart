import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/domain/admin_notifications.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/domain/inbox_grouping.dart';
import 'package:jovx_admin_flutter/features/admin_notifications/presentation/admin_notifications_strings.dart';

AdminNotice _n(String id, DateTime at, {bool read = false}) => AdminNotice(
  id: id,
  kind: 'ADMIN_SUPPORT_MESSAGE',
  title: id,
  body: '',
  read: read,
  createdAt: at,
  actionType: 'support_waiting',
  actionValue: '',
);

void main() {
  final now = DateTime(2026, 12, 16, 12);

  group('groupInbox', () {
    test('unread comes first whatever its age, the read ones follow by day', () {
      final groups = groupInbox([
        _n('read-old', DateTime(2026, 12, 1), read: true),
        _n('read-today', DateTime(2026, 12, 16, 8), read: true),
        _n('unread-old', DateTime(2026, 11, 20)),
        _n('read-yesterday', DateTime(2026, 12, 15, 23, 59), read: true),
        _n('unread-new', DateTime(2026, 12, 16, 11)),
      ], now);

      expect(groups.map((g) => g.section), [
        InboxSection.needsAction,
        InboxSection.today,
        InboxSection.yesterday,
        InboxSection.older,
      ]);
      expect(groups[0].items.map((n) => n.id), ['unread-new', 'unread-old']);
      expect(groups[1].items.single.id, 'read-today');
      expect(groups[2].items.single.id, 'read-yesterday');
      expect(groups[3].items.single.id, 'read-old');
    });

    test('the day changes at midnight, not after 24 hours', () {
      final groups = groupInbox([
        _n('just-after-midnight', DateTime(2026, 12, 16, 0, 1), read: true),
        _n('just-before-midnight', DateTime(2026, 12, 15, 23, 59), read: true),
        _n('two-days', DateTime(2026, 12, 14, 12), read: true),
      ], now);
      final byId = {
        for (final g in groups)
          for (final n in g.items) n.id: g.section,
      };
      expect(byId['just-after-midnight'], InboxSection.today);
      expect(byId['just-before-midnight'], InboxSection.yesterday);
      expect(byId['two-days'], InboxSection.older);
    });

    test('empty groups are left out and the newest comes first inside a group', () {
      expect(groupInbox(const [], now), isEmpty);
      final groups = groupInbox([
        _n('a', DateTime(2026, 12, 16, 9), read: true),
        _n('b', DateTime(2026, 12, 16, 10), read: true),
      ], now);
      expect(groups, hasLength(1));
      expect(groups.single.section, InboxSection.today);
      expect(groups.single.items.map((n) => n.id), ['b', 'a']);
    });
  });

  group('relativeTime', () {
    const strings = AdminNotificationsStrings();
    test('shows minutes, then hours, then the date', () {
      expect(strings.relativeTime(DateTime(2026, 12, 16, 11, 59, 40), now), 'الآن');
      expect(strings.relativeTime(DateTime(2026, 12, 16, 11, 30), now), 'قبل 30 د');
      expect(strings.relativeTime(DateTime(2026, 12, 16, 9), now), 'قبل 3 س');
      expect(strings.relativeTime(DateTime(2026, 12, 14, 9), now), '2026-12-14');
    });
  });
}
