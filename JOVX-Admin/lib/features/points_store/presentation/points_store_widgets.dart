import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/points_store.dart';
import 'points_store_strings.dart';

/// Loading, failed (with retry) and empty states shared by the lists.
class PointsStoreStateView extends StatelessWidget {
  final bool loading;
  final bool failed;

  /// Why the read failed; a missing permission says so instead of blaming
  /// the connection.
  final PointsStoreFailure? failure;
  final bool empty;
  final String emptyText;
  final VoidCallback onRetry;
  final Widget Function() builder;

  const PointsStoreStateView({
    super.key,
    required this.loading,
    required this.failed,
    this.failure,
    required this.empty,
    required this.emptyText,
    required this.onRetry,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    if (loading && empty) {
      return const Center(child: CircularProgressIndicator());
    }
    final message = failure == PointsStoreFailure.forbidden
        ? PointsStoreStrings.noPermission
        : failure == PointsStoreFailure.network || failure == null
        ? PointsStoreStrings.loadFailed
        : PointsStoreStrings.failure(failure!);
    if (failed && empty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, key: const Key('points-store-error'), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('points-store-retry'),
              onPressed: onRetry,
              child: const Text(PointsStoreStrings.retry),
            ),
          ],
        ),
      );
    }
    if (empty) {
      return Center(child: SingleChildScrollView(child: EmptyState(emptyText)));
    }
    if (!failed) return builder();
    // The rows on screen are still the ones asked for, but the last read
    // (a refresh or the next page) failed: say so, with a retry.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('points-store-banner'),
          color: AdminPalette.dangerSoft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: AdminPalette.danger),
                ),
              ),
              TextButton(
                key: const Key('points-store-banner-retry'),
                onPressed: onRetry,
                child: const Text(PointsStoreStrings.retry),
              ),
            ],
          ),
        ),
        Expanded(child: builder()),
      ],
    );
  }
}

/// A small coloured label (state of a product or a reservation).
class PointsStoreBadge extends StatelessWidget {
  final String text;
  final Color color;

  const PointsStoreBadge(this.text, {super.key, this.color = AdminPalette.forest});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(AdminRadius.small),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

/// «عرض المزيد» under a paged list.
class PointsStoreLoadMore extends StatelessWidget {
  final bool visible;
  final bool loading;
  final VoidCallback onPressed;

  const PointsStoreLoadMore({
    super.key,
    required this.visible,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox(height: 24);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: loading
            ? const CircularProgressIndicator()
            : OutlinedButton(
                key: const Key('points-store-load-more'),
                onPressed: onPressed,
                child: const Text(PointsStoreStrings.loadMore),
              ),
      ),
    );
  }
}
