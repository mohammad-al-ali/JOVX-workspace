import 'package:flutter/material.dart';

import 'points_store_strings.dart';

/// Asks for the reason of a cancellation; the member reads it. Returns the
/// trimmed reason, or null when the administration backs out. The confirm
/// button stays off while the reason is empty.
Future<String?> showCancelReservationDialog(
  BuildContext context, {
  required String productName,
}) => showDialog<String>(
  context: context,
  builder: (_) => _CancelDialog(productName: productName),
);

class _CancelDialog extends StatefulWidget {
  final String productName;
  const _CancelDialog({required this.productName});

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  final reason = TextEditingController();

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${PointsStoreStrings.cancelTitle} · ${widget.productName}'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(PointsStoreStrings.cancelHint),
        const SizedBox(height: 12),
        TextField(
          key: const Key('reward-cancel-reason'),
          controller: reason,
          maxLength: 300,
          minLines: 2,
          maxLines: 4,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: PointsStoreStrings.reasonLabel,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(PointsStoreStrings.back),
      ),
      FilledButton(
        key: const Key('reward-cancel-confirm'),
        onPressed: reason.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, reason.text.trim()),
        child: const Text(PointsStoreStrings.confirmCancel),
      ),
    ],
  );
}
