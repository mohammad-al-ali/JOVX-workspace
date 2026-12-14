import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';
import 'admin_common_strings.dart';

/// The one full-view load failure look: the [message] and a retry button.
///
/// For a failed action (save, delete) use `showAdminSnack(..., error: true)`
/// instead; this view is for a screen that could not load at all.
class AdminErrorView extends StatelessWidget {
  const AdminErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AdminSpace.lg,
        vertical: AdminSpace.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AdminText.body,
            ),
          ),
          const SizedBox(height: AdminSpace.sm),
          FilledButton(
            onPressed: onRetry,
            child: const Text(AdminCommonStrings.retry),
          ),
        ],
      ),
    ),
  );
}
