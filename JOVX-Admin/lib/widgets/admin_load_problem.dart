import 'package:flutter/material.dart';

import '../core/network/admin_api.dart';
import '../core/theme/admin_tokens.dart';

abstract final class AdminLoadProblemStrings {
  static const retry = 'إعادة المحاولة';
  static const preparingTitle = 'هذا القسم قيد التجهيز';
  static const preparingBody =
      'سيعمل هنا بعد نقله إلى الخادم الجديد. لا حاجة لإعادة المحاولة.';
}

/// What a screen shows when it has nothing to show because loading failed.
///
/// A screen whose server part has not moved yet ([adminScreenNotMovedText])
/// is told apart from a failure: trying again cannot help, so nothing asks
/// the staff member to.
class AdminLoadProblem extends StatelessWidget {
  const AdminLoadProblem({
    super.key,
    required this.message,
    this.onRetry,
    this.retryKey,
    this.compact = false,
  });

  final String message;

  /// Null while a try is running.
  final VoidCallback? onRetry;
  final Key? retryKey;

  /// A card at the top of its place, for a page that shows other work too.
  final bool compact;

  bool get _preparing => message.contains(adminScreenNotMovedText);

  @override
  Widget build(BuildContext context) =>
      compact ? _card(context) : _page(context);

  Widget _card(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: AdminSpace.md),
    child: Card(
      child: ListTile(
        leading: Icon(
          _preparing ? Icons.construction_outlined : Icons.cloud_off_outlined,
          color: _preparing ? AdminPalette.warning : AdminPalette.muted,
        ),
        title: Text(
          _preparing ? AdminLoadProblemStrings.preparingTitle : message,
        ),
        subtitle: _preparing
            ? Text(
                AdminLoadProblemStrings.preparingBody,
                style: Theme.of(context).textTheme.bodySmall,
              )
            : Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: retryKey,
                  onPressed: onRetry,
                  child: const Text(AdminLoadProblemStrings.retry),
                ),
              ),
      ),
    ),
  );

  Widget _page(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AdminSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _preparing ? AdminPalette.goldSoft : AdminPalette.softGray,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _preparing
                  ? Icons.construction_outlined
                  : Icons.cloud_off_outlined,
              size: 30,
              color: _preparing ? AdminPalette.warning : AdminPalette.muted,
            ),
          ),
          const SizedBox(height: AdminSpace.sm),
          if (_preparing) ...[
            Text(
              AdminLoadProblemStrings.preparingTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AdminSpace.xxs),
            Text(
              AdminLoadProblemStrings.preparingBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ] else ...[
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AdminSpace.sm),
            OutlinedButton.icon(
              key: retryKey,
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text(AdminLoadProblemStrings.retry),
            ),
          ],
        ],
      ),
    ),
  );
}

/// The text for a failed load: the server part that has not moved yet is named
/// as such, everything else keeps the screen's own [fallback].
String adminLoadFailure(Object? error, String fallback) =>
    error is AdminApiException &&
        adminErrorText(error) == adminScreenNotMovedText
    ? adminScreenNotMovedText
    : fallback;
