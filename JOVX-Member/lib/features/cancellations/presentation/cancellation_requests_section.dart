import 'package:flutter/material.dart';

import '../../../core/design/jovx_button_styles.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_cancellation_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/utils/jovx_quantity_text.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/cancellation_repository.dart';
import 'cancellation_controller.dart';

typedef _S = JovxCancellationStrings;

/// The cancellation requests waiting for the member, each with its sale and the two answers.
/// Takes no room when there is nothing to answer.
class CancellationRequestsSection extends StatelessWidget {
  const CancellationRequestsSection({super.key, required this.controller, this.onAnswered});

  final CancellationController controller;

  /// Called after the server recorded an answer, so the page can reload its totals.
  final VoidCallback? onAnswered;

  Future<void> _answer(BuildContext context, PendingCancellation item, {required bool accept}) async {
    final sure = await showJovxConfirm(
      context,
      title: accept ? _S.acceptTitle : _S.rejectTitle,
      body: accept ? _S.acceptBody : _S.rejectBody,
      confirmText: accept ? _S.accept : _S.reject,
      destructive: accept,
    );
    if (!sure) return;
    final recorded = await controller.answer(item, accept: accept);
    if (!recorded) return;
    if (context.mounted) showJovxSnack(context, accept ? _S.accepted : _S.rejected);
    onAnswered?.call();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final error = controller.error;
      if (error == null && controller.items.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: JovxSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null)
              Card(
                child: ListTile(
                  title: Text(error, style: const TextStyle(color: JovxColors.error)),
                  trailing: TextButton(onPressed: controller.load, child: Text(_S.retry)),
                ),
              ),
            for (final item in controller.items)
              _RequestCard(
                key: ValueKey('cancellation-${item.id}'),
                item: item,
                busy: controller.busy,
                onAccept: () => _answer(context, item, accept: true),
                onReject: () => _answer(context, item, accept: false),
              ),
          ],
        ),
      );
    },
  );
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    super.key,
    required this.item,
    required this.busy,
    required this.onAccept,
    required this.onReject,
  });

  final PendingCancellation item;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  static String _money(int amount) => '${JovxCurrency.formatSyp(amount)} ${_S.currency}';

  static String _dateTime(DateTime date) {
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: JovxColors.gray))),
        const SizedBox(width: JovxSpacing.sm),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final soldAt = item.soldAt;
    final expiresAt = item.expiresAt;
    final hours = expiresAt?.difference(DateTime.now()).inHours;
    return Card(
      margin: const EdgeInsets.only(bottom: JovxSpacing.sm),
      color: JovxColors.warmSoft,
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _S.title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: JovxColors.evergreen,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: JovxSpacing.xs),
            Text(_S.explanation),
            const Divider(),
            Text(item.storeName, style: const TextStyle(fontWeight: FontWeight.w700)),
            for (final line in item.lines) _row(jovxQuantityText(line.name, '${line.quantity}'), _money(line.net)),
            const Divider(),
            _row(_S.paid, _money(item.netAmount)),
            _row(_S.saving, _money(item.discountAmount)),
            _row(_S.points, JovxCurrency.formatNumber(item.points)),
            if (item.buyerName.isNotEmpty) _row(_S.buyer, item.buyerName),
            if (item.sellerName.isNotEmpty) _row(_S.seller, item.sellerName),
            if (soldAt != null) _row(_S.date, _dateTime(soldAt)),
            if (item.reason.isNotEmpty) _row(_S.reason, item.reason),
            if (hours != null) ...[
              const SizedBox(height: JovxSpacing.xs),
              Text(
                hours < 1 ? _S.lessThanHour : _S.hoursLeft(hours),
                style: const TextStyle(color: JovxColors.warning, fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: JovxSpacing.sm),
            FilledButton(
              key: Key('cancellation-accept-${item.id}'),
              style: JovxButtonStyles.destructive,
              onPressed: busy ? null : onAccept,
              child: Text(_S.accept),
            ),
            const SizedBox(height: JovxSpacing.xs),
            OutlinedButton(
              key: Key('cancellation-reject-${item.id}'),
              style: JovxButtonStyles.secondary,
              onPressed: busy ? null : onReject,
              child: Text(_S.reject),
            ),
          ],
        ),
      ),
    );
  }
}
