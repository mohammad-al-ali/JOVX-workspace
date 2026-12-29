import 'package:flutter/material.dart';

import '../domain/admin_notifications.dart';
import '../domain/inbox_grouping.dart';
import 'admin_notifications_controllers.dart';
import 'admin_notifications_strings.dart';
import 'notifications_state_views.dart';

/// The staff inbox: unread notices first, then the read ones by day.
class AdminInboxTab extends StatelessWidget {
  const AdminInboxTab({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.clock,
  });

  static const _strings = AdminNotificationsStrings();

  final AdminInboxController controller;
  final void Function(AdminNotice notice) onOpen;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c.loading && c.inbox.items.isEmpty) return const NotificationsLoading();
    if (c.failure != null && c.inbox.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: c.load,
        child: NotificationsMessage(
          text: _strings.failure(c.failure!),
          retryLabel: _strings.retry,
          onRetry: c.load,
        ),
      );
    }
    if (c.inbox.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: c.load,
        child: NotificationsMessage(text: _strings.emptyInbox),
      );
    }
    final now = clock();
    final rows = <Widget>[];
    for (final group in groupInbox(c.inbox.items, now)) {
      rows.add(_SectionHeader(_title(group.section)));
      for (final notice in group.items) {
        rows.add(_NoticeRow(notice: notice, now: now, onTap: () => onOpen(notice)));
      }
    }
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        children: rows,
      ),
    );
  }

  static String _title(InboxSection section) => switch (section) {
    InboxSection.needsAction => _strings.sectionNeedsAction,
    InboxSection.today => _strings.sectionToday,
    InboxSection.yesterday => _strings.sectionYesterday,
    InboxSection.older => _strings.sectionOlder,
  };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({
    required this.notice,
    required this.now,
    required this.onTap,
  });

  static const _strings = AdminNotificationsStrings();

  final AdminNotice notice;
  final DateTime now;
  final VoidCallback onTap;

  /// A neutral icon per kind the server raises for staff.
  static IconData _icon(String kind) => switch (kind) {
    'ADMIN_PARTNER_PENDING' => Icons.storefront_outlined,
    'ADMIN_RENEWAL_REQUESTED' => Icons.autorenew_rounded,
    'ADMIN_SUPPORT_MESSAGE' => Icons.support_agent_outlined,
    'ADMIN_TOPUP_REQUESTED' => Icons.account_balance_wallet_outlined,
    'ADMIN_REFUND_REQUESTED' => Icons.assignment_return_outlined,
    'ADMIN_DELETION_REQUESTED' => Icons.person_remove_outlined,
    _ => Icons.notifications_none_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      key: ValueKey('notice-${notice.id}'),
      leading: CircleAvatar(
        backgroundColor: scheme.surfaceContainerHighest,
        foregroundColor: scheme.onSurfaceVariant,
        child: Icon(_icon(notice.kind), size: 20),
      ),
      title: Text(
        notice.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: notice.read ? FontWeight.w500 : FontWeight.w800,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            notice.body.isEmpty ? _strings.kind(notice.kind) : notice.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            _strings.relativeTime(notice.createdAt.toLocal(), now.toLocal()),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!notice.read) ...[
            Container(
              key: ValueKey('unread-dot-${notice.id}'),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
            ),
          ],
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
        ],
      ),
      onTap: onTap,
    );
  }
}
