import 'package:flutter/material.dart';
import '../../core/network/admin_api.dart';

class GroceryDeleteReceiptDialog extends StatefulWidget {
  final String productName;
  final Future<void> Function() onDelete;
  const GroceryDeleteReceiptDialog({super.key, required this.productName, required this.onDelete});

  @override
  State<GroceryDeleteReceiptDialog> createState() => _GroceryDeleteReceiptDialogState();
}

class _GroceryDeleteReceiptDialogState extends State<GroceryDeleteReceiptDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      await widget.onDelete();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final code = error is AdminApiException ? error.code : '';
      setState(() {
        _busy = false;
        _error = switch (code) {
          'RECEIPT_RESERVED' => 'لا يمكن حذف الاستلام لأن جزءًا من كميته محجوز لطلب.',
          'RECEIPT_ALREADY_USED' => 'لا يمكن حذف الاستلام لأن كميته استُخدمت أو عُدّلت.',
          'RECEIPT_NOT_FOUND' => 'هذا الاستلام غير موجود. ارجع وحدّث القائمة.',
          'RECEIPT_LINK_INVALID' => 'تعذّر مطابقة الاستلام مع سجله. لم تتغير أي كمية.',
          'ADMIN_ROLE_FORBIDDEN' => 'حسابك لا يملك صلاحية حذف الاستلام.',
          _ => 'تعذّر تأكيد الحذف. تحقق من الاتصال ثم أعد المحاولة.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const Text('حذف الاستلام'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.productName),
            const SizedBox(height: 12),
            const Text('حذف هذا الاستلام وسحب كميته من المخزون؟'),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: const Text('رجوع')),
        FilledButton(
          onPressed: _busy ? null : _delete,
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          child: Text(_busy ? 'جارٍ الحذف…' : 'حذف'),
        ),
      ],
    ),
  );
}
