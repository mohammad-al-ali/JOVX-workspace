import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../domain/notification_models.dart';
import 'notifications_strings.dart';

/// One notification of the inbox: a round neutral icon, the title, a line or two
/// of body, the time, and a dot while unread.
class NotificationRow extends StatelessWidget {
  const NotificationRow({
    super.key,
    required this.item,
    required this.now,
    required this.busy,
    required this.onTap,
  });

  final JovxNotificationItem item;

  /// The moment the relative time is counted to.
  final DateTime now;

  /// The row is being opened: it shows a progress mark and ignores taps.
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final body = item.body;
    final created = item.createdAt;

    return Material(
      color: item.unread ? JovxColors.mintSoft.withValues(alpha: .6) : Colors.transparent,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RowIcon(icon: _iconOf(item)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: JovxColors.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (created != null) ...[
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              JovxNotificationsStrings.relative(created, now),
                              maxLines: 1,
                              style: const TextStyle(color: JovxColors.gray, fontSize: 11.5),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: JovxColors.gray, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(
                width: 22,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: busy
                      ? const Center(
                          child: SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : item.unread
                      ? Center(
                          child: Container(
                            key: const Key('notification-unread-dot'),
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: JovxColors.emerald, shape: BoxShape.circle),
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(color: JovxColors.softGray, shape: BoxShape.circle),
      child: Icon(icon, color: JovxColors.charcoal, size: 21),
    );
  }
}

/// The neutral icon of a notification: by its kind when that has one of its
/// own, else by its category.
IconData _iconOf(JovxNotificationItem item) {
  if (item.kind == 'sale_receipt') return Icons.receipt_long_outlined;
  switch (item.category) {
    case 'support':
      return Icons.support_agent_rounded;
    case 'prizes':
      return Icons.emoji_events_outlined;
    case 'offers':
      return Icons.local_offer_outlined;
    case 'partners':
      return Icons.storefront_outlined;
    case 'membership':
      return Icons.workspace_premium_outlined;
    case 'savings':
      return Icons.account_balance_wallet_outlined;
    case 'orders':
      return Icons.receipt_long_outlined;
    case 'account':
      return Icons.person_outline_rounded;
    case 'store':
      return Icons.shopping_bag_outlined;
    default:
      return Icons.notifications_none_rounded;
  }
}
