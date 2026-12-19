/// How the staff inbox is laid out: unread notices first, then the read ones
/// by day. Display only; which notices exist and which are read is the
/// server's.
library;

import 'admin_notifications.dart';

enum InboxSection { needsAction, today, yesterday, older }

final class InboxGroup {
  const InboxGroup(this.section, this.items);

  final InboxSection section;
  final List<AdminNotice> items;
}

/// Groups [items] for display. Unread ones come first under
/// [InboxSection.needsAction]; the read ones follow under today, yesterday and
/// older, judged by the calendar day (local time) of [now]. Inside a group the
/// newest comes first. Empty groups are left out.
List<InboxGroup> groupInbox(List<AdminNotice> items, DateTime now) {
  final today = _day(now.toLocal());
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  final buckets = {for (final s in InboxSection.values) s: <AdminNotice>[]};

  for (final notice in items) {
    if (!notice.read) {
      buckets[InboxSection.needsAction]!.add(notice);
      continue;
    }
    final day = _day(notice.createdAt.toLocal());
    final section = day == today
        ? InboxSection.today
        : day == yesterday
        ? InboxSection.yesterday
        : InboxSection.older;
    buckets[section]!.add(notice);
  }

  return [
    for (final entry in buckets.entries)
      if (entry.value.isNotEmpty)
        InboxGroup(
          entry.key,
          [...entry.value]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        ),
  ];
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
