import '../store/order_actions.dart';
import 'package:flutter/material.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_numbers.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';

String groceryDeadlineLabel(dynamic raw) {
  final utc = DateTime.tryParse('$raw');
  if (utc == null) return 'موعد الوصول: غير محدد في هذا الطلب';
  final d = utc.toUtc().add(const Duration(hours: 3));
  String two(int n) => '$n'.padLeft(2, '0');
  return 'الوصول قبل ${d.year}-${two(d.month)}-${two(d.day)} · ${two(d.hour)}:${two(d.minute)} (توقيت سوريا)';
}

class GroceryWhatsAppCard extends StatefulWidget {
  final AdminRepository repository;
  final Map<String, dynamic> order;
  final Future<void> Function() onRefresh;
  const GroceryWhatsAppCard({
    super.key,
    required this.repository,
    required this.order,
    required this.onRefresh,
  });
  @override
  State<GroceryWhatsAppCard> createState() => _GroceryWhatsAppCardState();
}

class _GroceryWhatsAppCardState extends State<GroceryWhatsAppCard> {
  bool busy = false;
  String get id => s(widget.order['id']);
  List<Map<String, dynamic>> get items => mapList(widget.order['items']);

  Future<void> _refresh() async {
    try {
      await widget.onRefresh();
    } catch (_) {
      if (mounted) {
        showAdminSnack(
          context,
          'تعذر تحديث الشاشة؛ حدّث الطلب قبل تكرار الإجراء.',
          error: true,
        );
      }
    }
  }

  Future<void> _openWhatsApp() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      // Idempotent: safe after a timeout or when re-opening an unsent draft.
      final draft = await widget.repository.groceryOrderAction(
        s(widget.order['status']) == 'placed'
            ? 'start_whatsapp'
            : 'whatsapp_draft',
        {'order_id': id},
      );
      if (!mounted) return;
      await openOrderArchive(context, draft);
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } finally {
      await _refresh();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _complete() async {
    if (busy) return;
    if (!items.any((i) => s(i['sale_type']) == 'weight')) {
      await _action('complete_whatsapp', {
        'payment_collected': true,
        'actual_quantities': <String, dynamic>{},
      });
      return;
    }
    final weights = <String, TextEditingController>{
      for (final item in items.where((i) => s(i['sale_type']) == 'weight'))
        s(item['id']): TextEditingController(),
    };
    final form = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الأوزان الفعلية'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            // An error left by a save attempt goes as soon as the field is fixed.
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'أدخل الوزن الذي سُلّم للزبون لحساب المبلغ والمخزون بدقة.',
                ),
                for (final item in items.where(
                  (i) => weights.containsKey(s(i['id'])),
                ))
                  TextFormField(
                    controller: weights[s(item['id'])],
                    inputFormatters: const [AdminDecimalInputFormatter()],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText:
                          'الوزن الفعلي: ${s(item['product_name_snapshot'])} (${s(item['unit_code'])})',
                    ),
                    validator: (value) {
                      final qty = parseAdminDecimal(value ?? '');
                      return qty == null || qty <= 0
                          ? 'أدخل الوزن الفعلي'
                          : null;
                    },
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('حفظ وتم التسليم'),
          ),
        ],
      ),
    );
    final quantities = <String, dynamic>{
      for (final entry in weights.entries)
        entry.key: parseAdminDecimal(entry.value.text),
    };
    // Dialog route can still be animating; controllers remain valid until next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in weights.values) {
        c.dispose();
      }
    });
    if (confirmed != true || !mounted) return;
    await _action('complete_whatsapp', {
      'payment_collected': true,
      'actual_quantities': quantities,
    });
  }

  Future<void> _cancel() async {
    final reason = await orderCancellationReason(context);
    if (reason == null || !mounted) return;
    final started =
        s(mapOf(widget.order['address_snapshot'])['delivery_channel']) ==
        'whatsapp';
    await _action(started ? 'cancel_whatsapp' : 'cancel_order', {
      'reason': reason,
    });
  }

  Future<void> _action(String action, Map<String, dynamic> data) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.repository.groceryOrderAction(action, {
        'order_id': id,
        ...data,
      });
      if (mounted) {
        showAdminSnack(
          context,
          action == 'complete_whatsapp'
              ? 'تم التسليم والتحصيل'
              : action == 'announce_ready'
              ? 'تم إشعار الزبون بحالة الطلب'
              : 'تم إلغاء الطلب',
        );
      }
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } finally {
      await _refresh();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final address = mapOf(widget.order['address_snapshot']);
    final status = s(widget.order['status']);
    final confirmed = {'confirmed', 'picking'}.contains(status);
    final ready = {'ready', 'out_for_delivery'}.contains(status);
    final pickup = s(widget.order['payment_method']) == 'cash_on_pickup';
    final statusLabel = ready
        ? (pickup ? 'جاهز للاستلام' : 'في الطريق')
        : confirmed
        ? 'تم التأكيد'
        : 'جديد';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${s(widget.order['order_number'])} · $statusLabel',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            Text(
              s(
                address['recipient_name'],
                s(address['name'], 'زبون دكان الحارة'),
              ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (s(address['phone']).isNotEmpty)
              Text(
                s(address['phone']),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.right,
              ),
            Text(
              dateTimeText(widget.order['created_at']),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            for (final item in items)
              Text(
                '${item['requested_quantity']} × ${s(item['product_name_snapshot'])}',
              ),
            Text(
              [
                s(address['city']),
                s(address['area']),
                s(address['street']),
              ].where((v) => v.isNotEmpty).join(' — '),
            ),
            if (DateTime.tryParse(s(address['requested_delivery_before'])) !=
                null)
              Text(groceryDeadlineLabel(address['requested_delivery_before'])),
            if (s(address['note']).isNotEmpty)
              Text('ملاحظة: ${s(address['note'])}'),
            if (s(widget.order['customer_note']).isNotEmpty)
              Text(s(widget.order['customer_note'])),
            Text(
              '${widget.order['final_total_syp'] == null ? 'الإجمالي التقديري' : 'الإجمالي'}: ${money(widget.order['final_total_syp'] ?? widget.order['estimated_total_syp'])}',
            ),
            const SizedBox(height: 10),
            if (status == 'placed')
              FilledButton.icon(
                onPressed: busy ? null : _openWhatsApp,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('تأكيد الطلب وإرسال للأرشفة'),
              ),
            if (confirmed)
              FilledButton.icon(
                onPressed: busy ? null : () => _action('announce_ready', {}),
                icon: Icon(
                  pickup ? Icons.storefront : Icons.local_shipping_outlined,
                ),
                label: Text(pickup ? 'جاهز للاستلام' : 'انطلق للتوصيل'),
              ),
            if (ready) ...[
              FilledButton.icon(
                onPressed: busy ? null : _complete,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('تم التسليم'),
              ),
              const Text('اضغط بعد تسليم الطلب فعليًا وتحصيل المبلغ المستحق.'),
            ],
            if (confirmed || ready)
              TextButton.icon(
                onPressed: busy ? null : _openWhatsApp,
                icon: const Icon(Icons.chat_outlined),
                label: const Text('إعادة فتح رسالة الأرشفة'),
              ),
            TextButton(
              onPressed: busy ? null : _cancel,
              child: const Text('إلغاء الطلب'),
            ),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

Future<void> editGroceryWhatsAppPhone(
  BuildContext context,
  AdminRepository repository,
  String current,
  Future<void> Function() refresh,
) async {
  final controller = TextEditingController(text: current);
  final form = GlobalKey<FormState>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('رقم واتساب الأرشفة'),
      content: Form(
        key: form,
        // An error left by a save attempt goes as soon as the field is fixed.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(hintText: '0939709662'),
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'أدخل رقم الأرشفة' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('رجوع'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(ctx, true);
          },
          child: const Text('حفظ'),
        ),
      ],
    ),
  );
  final phone = controller.text.trim();
  WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  if (ok != true) return;
  try {
    await repository.groceryOrderAction('set_delivery_whatsapp', {
      'phone': phone,
    });
    await refresh();
    if (context.mounted) showAdminSnack(context, 'تم حفظ رقم الأرشفة');
  } on AdminApiException catch (e) {
    if (context.mounted) {
      showAdminSnack(context, adminErrorText(e), error: true);
    }
  }
}
