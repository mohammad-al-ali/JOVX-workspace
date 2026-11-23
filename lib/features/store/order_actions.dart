import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/utils/admin_utils.dart';

String? nextOrderStep(String status, String method) => switch (status) {
  'pending' => 'accepted',
  'accepted' ||
  'preparing' => method == 'delivery' ? 'out_for_delivery' : 'ready',
  'ready' => method == 'delivery' ? 'out_for_delivery' : 'completed',
  'out_for_delivery' => 'completed',
  _ => null,
};

String orderStepLabel(String step) => switch (step) {
  'accepted' => 'تأكيد الطلب وإرسال للأرشفة',
  'ready' => 'جاهز للاستلام',
  'out_for_delivery' => 'انطلق للتوصيل',
  'completed' => 'تم التسليم',
  _ => 'إلغاء الطلب',
};

Future<void> openOrderArchive(
  BuildContext context,
  Map<String, dynamic> draft,
) async {
  try {
    final opened = await const MethodChannel('jovx/admin_whatsapp')
        .invokeMethod<bool>('open', {
          'phone': s(draft['phone']),
          'message': s(draft['message']),
        });
    if (opened == true) return;
  } catch (_) {
    /* The order stays confirmed; only archive opening is retried. */
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('الطلب مؤكّد · تعذر فتح واتساب'),
      content: SingleChildScrollView(
        child: SelectableText(
          'الرقم: +${s(draft['phone'])}\n\n${s(draft['message'])}',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('إغلاق'),
        ),
        FilledButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: s(draft['message'])));
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('نسخ الرسالة'),
        ),
      ],
    ),
  );
}

Future<String?> orderCancellationReason(BuildContext context) async {
  var reason = '';
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: TextField(
          autofocus: true,
          maxLength: 250,
          onChanged: (value) => setLocal(() => reason = value.trim()),
          decoration: const InputDecoration(
            labelText: 'سبب الإلغاء',
            hintText: 'اكتب السبب لإبلاغ الزبون وتسجيله',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: reason.length < 2
                ? null
                : () => Navigator.pop(ctx, reason),
            child: const Text('إلغاء الطلب'),
          ),
        ],
      ),
    ),
  );
}

Future<String?> partnerInterventionReason(
  BuildContext context,
  String seller,
  String step,
) async {
  var reason = '';
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: const Text('تدخل إداري نيابةً عن الشريك'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('التنفيذ مسؤولية $seller. استخدم هذا الإجراء بعد التنسيق معه. سيُسجّل أنك نفّذت الخطوة نيابةً عنه.'),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                maxLength: 250,
                onChanged: (value) => setLocal(() => reason = value.trim()),
                decoration: InputDecoration(
                  labelText: step == 'cancelled' ? 'سبب التدخل والإلغاء' : 'سبب التدخل وكيف تم التنسيق',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('رجوع')),
          FilledButton(
            onPressed: reason.length < 5 ? null : () => Navigator.pop(ctx, reason),
            child: const Text('تنفيذ وتسجيل السبب'),
          ),
        ],
      ),
    ),
  );
}
