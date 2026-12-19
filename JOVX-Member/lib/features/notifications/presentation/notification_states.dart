import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import 'notification_day_groups.dart';
import 'notifications_strings.dart';

/// The small header over a day's notifications.
class NotificationDayHeader extends StatelessWidget {
  const NotificationDayHeader({super.key, required this.day});

  final NotificationDay day;

  @override
  Widget build(BuildContext context) {
    final label = switch (day) {
      NotificationDay.today => JovxNotificationsStrings.today,
      NotificationDay.yesterday => JovxNotificationsStrings.yesterday,
      NotificationDay.thisWeek => JovxNotificationsStrings.thisWeek,
      NotificationDay.older => JovxNotificationsStrings.older,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: const TextStyle(color: JovxColors.gray, fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Nothing to show yet: one icon, one sentence.
class NotificationsEmpty extends StatelessWidget {
  const NotificationsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(32, 120, 32, 32),
      child: Column(
        children: [
          Icon(Icons.notifications_none_rounded, size: 48, color: JovxColors.gray),
          SizedBox(height: 12),
          Text(
            JovxNotificationsStrings.empty,
            textAlign: TextAlign.center,
            style: TextStyle(color: JovxColors.gray, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

/// The inbox could not be loaded: one sentence and a retry button.
class NotificationsError extends StatelessWidget {
  const NotificationsError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 120, 32, 32),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: JovxColors.ink, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            key: const Key('notifications-retry'),
            onPressed: onRetry,
            child: const Text(JovxNotificationsStrings.retry),
          ),
        ],
      ),
    );
  }
}

/// The end of the list: one quiet button, or a progress mark while it loads.
class NotificationsLoadMore extends StatelessWidget {
  const NotificationsLoadMore({super.key, required this.loading, required this.onPressed});

  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: loading
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
            : TextButton(
                key: const Key('notifications-load-more'),
                onPressed: onPressed,
                child: const Text(JovxNotificationsStrings.loadMore),
              ),
      ),
    );
  }
}

/// A refresh failed while the earlier notifications are still on screen.
class NotificationsErrorLine extends StatelessWidget {
  const NotificationsErrorLine({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(message, style: const TextStyle(color: JovxColors.error, fontSize: 13, height: 1.4)),
          ),
          TextButton(onPressed: onRetry, child: const Text(JovxNotificationsStrings.retry)),
        ],
      ),
    );
  }
}
