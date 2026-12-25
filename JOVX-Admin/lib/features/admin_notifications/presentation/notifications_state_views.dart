import 'package:flutter/material.dart';

import '../../../widgets/admin_widgets.dart';

/// The one centred spinner of the notification tabs.
class NotificationsLoading extends StatelessWidget {
  const NotificationsLoading({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// One sentence, and a retry button when something can be retried. It scrolls
/// (always), so a [RefreshIndicator] around it can be pulled.
class NotificationsMessage extends StatelessWidget {
  const NotificationsMessage({
    super.key,
    required this.text,
    this.retryLabel,
    this.onRetry,
  });

  final String text;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onRetry == null)
                  EmptyState(text, icon: Icons.notifications_none_rounded)
                else
                  Text(text, textAlign: TextAlign.center),
                if (onRetry != null) ...[
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: onRetry,
                    child: Text(retryLabel ?? ''),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
