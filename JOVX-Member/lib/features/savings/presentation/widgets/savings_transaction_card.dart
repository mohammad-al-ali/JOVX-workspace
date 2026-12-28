import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_radius.dart';
import '../../../../core/utils/jovx_currency.dart';
import '../../domain/savings_models.dart';

const _currency = 'ل.س';

String _money(int value) => JovxCurrency.formatSyp(value);

String _dateTime(DateTime date) {
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day/$month/${local.year} $hour:$minute';
}

/// Whether the branch says more than the store's name above it.
bool _hasOwnBranchName(SavingsTransaction row) {
  final branch = row.branchName.trim();
  return branch.isNotEmpty && branch != row.partnerName.trim();
}

/// One purchase of the savings history; a tap opens its details.
class SavingsTransactionCard extends StatelessWidget {
  final SavingsTransaction row;
  const SavingsTransactionCard({super.key, required this.row});

  @override
  Widget build(BuildContext context) => _transactionCard(context, row);
}

Widget _transactionCard(BuildContext context, SavingsTransaction row) {
  final reversed = row.isReversed;
  final sourceColor = reversed
      ? JovxColors.error
      : row.isStore
      ? JovxColors.emerald
      : JovxColors.success;

  return Card(
    margin: const EdgeInsets.only(bottom: 10),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => showSavingsDetails(context, row),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sourceColor.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(JovxRadii.sm),
              ),
              child: Icon(
                reversed
                    ? Icons.undo
                    : row.isStore
                    ? Icons.shopping_bag_outlined
                    : Icons.receipt_long_outlined,
                color: sourceColor,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          row.partnerName,
                          style: const TextStyle(
                            color: JovxColors.evergreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _statusPill(
                        reversed
                            ? 'معكوسة'
                            : row.isStore
                            ? 'المتجر'
                            : 'شريك',
                        sourceColor,
                      ),
                    ],
                  ),
                  if (row.isStore && row.reference.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'طلب ${row.reference}',
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ] else if (_hasOwnBranchName(row)) ...[
                    const SizedBox(height: 2),
                    Text(
                      row.branchName,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _amountBox(
                          context,
                          row.isStore ? 'قبل الخصم' : 'الفاتورة',
                          '${_money(row.grossSyp)} $_currency',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _amountBox(
                          context,
                          reversed ? 'التوفير الملغى' : 'وفّرت',
                          '${_money(row.discountSyp)} $_currency',
                          emphasize: !reversed,
                        ),
                      ),
                    ],
                  ),
                  if (row.confirmedAt != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _dateTime(row.confirmedAt!),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: JovxColors.emerald),
          ],
        ),
      ),
    ),
  );
}

Widget _amountBox(
  BuildContext context,
  String label,
  String amount, {
  bool emphasize = false,
}) {
  return Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: emphasize ? JovxColors.warmSoft : JovxColors.softWhite,
      borderRadius: BorderRadius.circular(JovxRadii.sm),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          amount,
          style: TextStyle(
            color: emphasize ? JovxColors.warning : JovxColors.evergreen,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

Widget _statusPill(String text, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(JovxRadii.pill),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

Future<void> showSavingsDetails(
  BuildContext context,
  SavingsTransaction row,
) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                row.partnerName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: JovxColors.evergreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (row.isStore && row.reference.isNotEmpty)
                Text('طلب ${row.reference}', textDirection: TextDirection.ltr)
              else if (_hasOwnBranchName(row))
                Text(row.branchName),
              const SizedBox(height: 18),
              _detailRow(
                row.isStore ? 'القيمة قبل الخصم' : 'قيمة الفاتورة',
                '${_money(row.grossSyp)} $_currency',
              ),
              _detailRow(
                row.isStore ? 'التوفير' : 'قيمة الخصم',
                '${_money(row.discountSyp)} $_currency',
              ),
              _detailRow(
                row.isStore ? 'سعر العضو للمنتجات' : 'الصافي بعد الخصم',
                '${_money(row.netSyp)} $_currency',
              ),
              if (row.isStore && row.deliverySyp > 0)
                _detailRow(
                  'رسوم التوصيل',
                  '${_money(row.deliverySyp)} $_currency',
                ),
              if (row.isStore && row.paidTotalSyp > 0)
                _detailRow(
                  'إجمالي الطلب',
                  '${_money(row.paidTotalSyp)} $_currency',
                ),
              _detailRow('المصدر', row.isStore ? 'متجر JOVX' : 'شريك JOVX'),
              _detailRow(
                'الحالة',
                row.isReversed ? 'عملية معكوسة' : 'توفير مؤكد',
              ),
              if (row.confirmedAt != null)
                _detailRow('تاريخ العملية', _dateTime(row.confirmedAt!)),
              if (row.reversedAt != null)
                _detailRow('تاريخ العكس', _dateTime(row.reversedAt!)),
              const SizedBox(height: 8),
              Text(
                row.isStore && row.reference.isNotEmpty
                    ? 'مرجع الطلب: ${row.reference}'
                    : 'رقم العملية: ${row.id}',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _detailRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            color: JovxColors.evergreen,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}
