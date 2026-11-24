import 'package:flutter/material.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import 'grocery_receipt_input.dart';
import 'grocery_receipt_store.dart';

class GroceryReceiveDialog extends StatefulWidget {
  const GroceryReceiveDialog({
    super.key,
    required this.repository,
    required this.products,
    this.receiptStore,
  });
  final AdminRepository repository;
  final List<Map<String, dynamic>> products;
  final GroceryReceiptStore? receiptStore;
  @override
  State<GroceryReceiveDialog> createState() => _GroceryReceiveState();
}

class _GroceryReceiveState extends State<GroceryReceiveDialog> {
  final quantity = TextEditingController(text: '1');
  final cost = TextEditingController();
  final expiry = TextEditingController();
  late final store =
      widget.receiptStore ?? GroceryReceiptStore(widget.repository.sessions);
  late String productId = s(widget.products.first['id']);
  Map<String, dynamic>? pending;
  bool loading = true, busy = false, storageFailed = false;
  String? error;
  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final saved = await store.read();
      if (!mounted) return;
      if (saved != null) {
        pending = saved;
        productId = s(saved['product_id']);
        quantity.text = s(saved['quantity']);
        cost.text = moneyInput(saved['unit_cost_syp']);
        expiry.text = s(saved['expiry_date']);
        error =
            'هناك استلام سابق لم تُحسم نتيجته. اضغط إعادة التحقق؛ لن تتكرر الكمية.';
      }
    } catch (_) {
      storageFailed = true;
      error = 'تعذر قراءة العملية المحفوظة. أغلق النافذة ثم حاول مجددًا.';
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    quantity.dispose();
    cost.dispose();
    expiry.dispose();
    super.dispose();
  }

  bool get tracksExpiry => widget.products.any(
    (p) => s(p['id']) == productId && b(p['track_expiry']),
  );
  Future<void> save() async {
    if (busy || loading || storageFailed) return;
    if (pending == null) {
      final qty = parseReceiptQuantity(quantity.text);
      final price = parseMoney(cost.text);
      final dateError = validReceiptExpiry(
        expiry.text,
        requiredDate: tracksExpiry,
      );
      if (qty == null || price == null || dateError != null) {
        setState(
          () => error =
              dateError ??
              'أدخل كمية موجبة وتكلفة صحيحة؛ الكسور حتى ثلاث خانات.',
        );
        return;
      }
      pending = {
        'request_key': GroceryReceiptStore.newKey(),
        'product_id': productId,
        'quantity': qty,
        'unit_cost_syp': price,
        'expiry_date': receiptLatinDigits(expiry.text),
        'supplier_id': null,
        'batch_code': '',
      };
    }
    setState(() {
      busy = true;
      error = null;
    });
    // Persist BEFORE sending. Even a crash or an uncertain response reuses this payload.
    try {
      await store.write(pending!);
    } catch (_) {
      if (mounted)
        setState(() {
          busy = false;
          error = 'تعذر حفظ العملية على الجهاز. لم تُرسل؛ أعد المحاولة.';
        });
      return;
    }
    try {
      await widget.repository.receiveGroceryStock(pending!);
      await store.clear();
      if (mounted) Navigator.pop(context, true);
    } on AdminApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'RECEIPT_REJECTED') {
        // The server explicitly confirms this transaction was rolled back.
        try {
          await store.clear();
          pending = null;
        } catch (_) {
          setState(() => error = 'تعذر تحديث العملية المحفوظة. أعد التحقق.');
          return;
        }
        setState(
          () => error = switch (e.data['reason']) {
            'EXPIRY_REQUIRED' => 'تاريخ الصلاحية مطلوب لهذا المنتج.',
            'EXPIRY_PAST' => 'لا يمكن استلام بضاعة منتهية الصلاحية.',
            'GROCERY_PRODUCT_NOT_FOUND' =>
              'المنتج لم يعد متاحًا؛ حدّث القائمة.',
            _ => 'لم يتم الاستلام. صحح الكمية أو التكلفة ثم أعد المحاولة.',
          },
        );
      } else {
        setState(
          () => error =
              'لم تُحسم نتيجة الاستلام. اضغط إعادة التحقق دون إنشاء استلام جديد؛ لن تتكرر الكمية.',
        );
      }
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'تعذر تأكيد النتيجة أو حفظها. أعد التحقق من العملية نفسها.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = loading || busy || pending != null || storageFailed;
    final known = widget.products.any((p) => s(p['id']) == productId);
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text('إضافة بضاعة'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (loading) const LinearProgressIndicator(),
                if (known)
                  DropdownButtonFormField<String>(
                    key: ValueKey('receipt_product_$productId'),
                    initialValue: productId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'المنتج'),
                    items: widget.products
                        .map(
                          (p) => DropdownMenuItem(
                            value: s(p['id']),
                            child: Text(s(p['name_ar'])),
                          ),
                        )
                        .toList(),
                    onChanged: locked
                        ? null
                        : (value) =>
                              setState(() => productId = value ?? productId),
                  )
                else
                  const Text(
                    'المنتج السابق غير موجود بالقائمة؛ يمكنك التحقق من الاستلام المحفوظ.',
                  ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('receipt_quantity'),
                  controller: quantity,
                  enabled: !locked,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'الكمية المستلمة',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('receipt_cost'),
                  controller: cost,
                  enabled: !locked,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'تكلفة الوحدة لهذه الدفعة',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('receipt_expiry'),
                  controller: expiry,
                  enabled: !locked,
                  decoration: InputDecoration(
                    labelText:
                        'الصلاحية YYYY-MM-DD (${tracksExpiry ? 'مطلوب' : 'اختياري'})',
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error!),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context, false),
            child: const Text('إغلاق'),
          ),
          FilledButton(
            onPressed: loading || busy || storageFailed ? null : save,
            child: Text(
              busy
                  ? 'جارٍ الحفظ…'
                  : pending == null
                  ? 'استلام'
                  : 'إعادة التحقق',
            ),
          ),
        ],
      ),
    );
  }
}
