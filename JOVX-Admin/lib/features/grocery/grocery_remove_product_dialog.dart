import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../../core/network/admin_api.dart';

class GroceryRemoveProductDialog extends StatefulWidget {
  final AdminRepository repository;
  final String productId;
  final String productName;
  const GroceryRemoveProductDialog({super.key, required this.repository, required this.productId, required this.productName});
  @override
  State<GroceryRemoveProductDialog> createState() => _GroceryRemoveProductDialogState();
}
class _GroceryRemoveProductDialogState extends State<GroceryRemoveProductDialog> {
  bool busy = false;
  String? error;
  Future<void> remove() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      final result = await widget.repository.groceryAction('remove_product', {'product_id': widget.productId});
      if (mounted) Navigator.pop(context, result['mode'] ?? 'deleted');
    } on AdminApiException catch (e) {
      if (mounted) {
        setState(() => error = switch (e.code) {
          'PRODUCT_HAS_STOCK' => 'للمنتج كمية موجودة أو محجوزة. عالجها أولًا من إدارة المتجر ثم دكان الحارة ثم المخزون.',
          'PRODUCT_HAS_OPEN_ORDERS' => 'المنتج مرتبط بطلب قائم. أكمل الطلب أو ألغِه أولًا.',
          _ => 'تعذر حذف المنتج. أعد المحاولة.',
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر الاتصال. أعد المحاولة.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => PopScope(canPop: !busy, child: AlertDialog(
    title: const Text('حذف المنتج'),
    content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('حذف «${widget.productName}» من قائمة المنتجات؟'),
      const SizedBox(height: 8),
      const Text('إذا كانت له حركات سابقة سيُؤرشف، وتبقى حركاته في السجل. لا يمكن حذفه مع وجود مخزون أو طلب قائم.'),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: AdminPalette.danger))),
    ]),
    actions: [
      TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: const Text('رجوع')),
      FilledButton(onPressed: busy ? null : remove, child: Text(busy ? 'جارٍ الحذف…' : 'حذف المنتج')),
    ],
  ));
}
