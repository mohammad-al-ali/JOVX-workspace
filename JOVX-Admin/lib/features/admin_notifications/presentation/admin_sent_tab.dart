import 'package:flutter/material.dart';

import '../../admin_messages/domain/admin_messages.dart';
import '../../admin_messages/presentation/admin_messages_controller.dart';
import '../../admin_messages/presentation/admin_messages_strings.dart';
import 'notifications_state_views.dart';

/// The broadcast messages already sent to members and partners.
class AdminSentTab extends StatelessWidget {
  const AdminSentTab({super.key, required this.controller});

  static const _strings = AdminMessagesStrings();

  final AdminMessagesController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c.loadingHistory && c.history.isEmpty) {
      return const NotificationsLoading();
    }
    final failure = c.historyFailure;
    if (failure != null && c.history.isEmpty) {
      return RefreshIndicator(
        onRefresh: c.loadHistory,
        child: NotificationsMessage(
          text: _strings.loadFailure(failure),
          retryLabel: _strings.retry,
          onRetry: c.loadHistory,
        ),
      );
    }
    if (c.history.isEmpty) {
      return RefreshIndicator(
        onRefresh: c.loadHistory,
        child: NotificationsMessage(text: _strings.emptyHistory),
      );
    }
    return RefreshIndicator(
      onRefresh: c.loadHistory,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: c.history.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, index) => _SentRow(message: c.history[index]),
      ),
    );
  }
}

class _SentRow extends StatelessWidget {
  const _SentRow({required this.message});

  static const _strings = AdminMessagesStrings();

  final SentMessage message;

  static String _two(int n) => n.toString().padLeft(2, '0');

  String get _when {
    final t = message.sentAt;
    return t == null
        ? ''
        : '${t.year}-${_two(t.month)}-${_two(t.day)} ${_two(t.hour)}:${_two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListTile(
      key: ValueKey('sent-${message.id}'),
      title: Text(message.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(
            '${_strings.audienceName(message.audience)} · ${_strings.recipientsOf(message.recipients)} · $_when',
            style: muted,
          ),
        ],
      ),
    );
  }
}
