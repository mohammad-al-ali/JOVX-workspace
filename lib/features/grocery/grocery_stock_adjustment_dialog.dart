import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';

class GroceryStockAdjustmentDialog extends StatefulWidget {
  final AdminRepository repository;
  final String productName;
  final List<Map<String, dynamic>> lots;
  const GroceryStockAdjustmentDialog({super.key, required this.repository,
    required this.productName, required this.lots});
  @override
  State<GroceryStockAdjustmentDialog> createState() => _StockAdjustmentState();
}

class _StockAdjustmentState extends State<GroceryStockAdjustmentDialog> {
  final quantity = TextEditingController();
  final note = TextEditingController();
  String kind = 'damaged';
  late String lotId = s(widget.lots.first['id']);
  bool busy = false;
  String error = '';
  @override
  void dispose() { quantity.dispose(); note.dispose(); super.dispose(); }

  Future<void> save() async {
    if (busy) return;
    var input = quantity.text.trim().replaceAll('٫', '.');
    for (var i = 0; i < 10; i++) { input = input.replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i'); }
    final value = double.tryParse(input);
    final lot = widget.lots.firstWhere((l) => s(l['id']) == lotId);
    final before = d(lot['on_hand_quantity']);
    final reserved = d(lot['reserved_quantity']);
    if (value == null || !value.isFinite || value < 0 ||
        (kind != 'correction' && value == 0)) {
      setState(() => error = 'أدخل كمية صحيحة.'); return;
    }
    final after = kind == 'correction' ? value : before - value;
    if (after < reserved) {
      setState(() => error = 'الكمية تتجاوز غير المحجوز من هذه الدفعة: ${before - reserved}.'); return;
    }
    if (kind == 'correction' && note.text.trim().length < 3) {
      setState(() => error = 'اكتب سبب تصحيح الكمية.'); return;
    }
    setState(() { busy = true; error = ''; });
    try {
      await widget.repository.groceryAction('adjust_lot', {
        'lot_id': lotId, 'expected_quantity': before, 'quantity': value,
        'kind': kind, 'note': note.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() => error = switch (e.code) {
        'STOCK_CHANGED_REFRESH' => 'تغير المخزون. ارجع وحدّث السجل قبل المحاولة.',
        'QUANTITY_BELOW_RESERVED' => 'لا يمكن خصم الكمية المحجوزة لطلبات الزبائن.',
        _ => adminErrorText(e),
      });
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تأكيد الحفظ. راجع سجل الحركات قبل المحاولة مجددًا.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text('تعديل كمية ${widget.productName}'),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(initialValue: lotId, isExpanded: true, itemHeight: null,
            decoration: const InputDecoration(labelText: 'الدفعة'),
            items: widget.lots.map((l) => DropdownMenuItem(value: s(l['id']),
              child: Text('${s(l['batch_code'], 'دفعة')} · صلاحية ${s(l['expiry_date'], 'غير محددة')} · كمية ${l['on_hand_quantity']}'))).toList(),
            onChanged: busy ? null : (v) => setState(() => lotId = v ?? lotId)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(initialValue: kind, isExpanded: true,
            decoration: const InputDecoration(labelText: 'السبب'),
            items: const [
              DropdownMenuItem(value: 'damaged', child: Text('تالف')),
              DropdownMenuItem(value: 'waste', child: Text('هدر')),
              DropdownMenuItem(value: 'expired', child: Text('منتهي الصلاحية')),
              DropdownMenuItem(value: 'supplier_return', child: Text('مرتجع إلى المصدر')),
              DropdownMenuItem(value: 'correction', child: Text('تصحيح خطأ إدخال')),
            ], onChanged: busy ? null : (v) => setState(() {kind = v ?? kind; quantity.clear();})),
          const SizedBox(height: 12),
          TextField(controller: quantity, enabled: !busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: kind == 'correction' ? 'الكمية الصحيحة في الدفعة' : 'الكمية المراد خصمها')),
          const SizedBox(height: 12),
          TextField(controller: note, enabled: !busy, maxLines: 2,
            decoration: InputDecoration(labelText: kind == 'correction' ? 'سبب التصحيح' : 'ملاحظة (اختياري)')),
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12),
            child: Text(error, style: const TextStyle(color: AdminPalette.danger))),
        ],
      ))),
      actions: [TextButton(onPressed: busy ? null : () => Navigator.pop(context, false), child: const Text('رجوع')),
        FilledButton(onPressed: busy ? null : save, child: Text(busy ? 'جارٍ الحفظ…' : 'حفظ'))],
    ),
  );
}
