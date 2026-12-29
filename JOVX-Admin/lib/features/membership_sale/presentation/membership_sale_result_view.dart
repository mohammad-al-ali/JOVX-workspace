import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/membership_sale.dart';
import 'membership_sale_strings.dart';

/// What the seller sees once the server recorded the sale.
class MembershipSaleResultView extends StatelessWidget {
  const MembershipSaleResultView({
    super.key,
    required this.sold,
    required this.onDone,
    this.sentRecoveryCode = true,
  });

  final SoldMembership sold;
  final VoidCallback onDone;

  /// Whether the printed recovery code was typed at this sale.
  final bool sentRecoveryCode;

  static const _strings = MembershipSaleStrings();

  @override
  Widget build(BuildContext context) {
    final expiresAt = sold.expiresAt;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.check_circle, size: 64, color: AdminPalette.forest),
        const SizedBox(height: 12),
        Text(
          _strings.soldTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 20),
        _Line(
          label: _strings.memberNumber,
          value: sold.memberNumber.isEmpty ? '—' : sold.memberNumber,
          valueKey: const Key('sale-member-number'),
        ),
        _Line(
          label: _strings.expiresAt,
          value: expiresAt == null ? '—' : _strings.date(expiresAt),
          valueKey: const Key('sale-expires-at'),
        ),
        const SizedBox(height: 16),
        Text(
          _strings.soldNote(sentRecoveryCode: sentRecoveryCode),
          style: const TextStyle(color: AdminPalette.muted),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('sale-done'),
          onPressed: onDone,
          child: Text(_strings.done),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          key: valueKey,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}
