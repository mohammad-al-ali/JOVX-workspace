import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/design/jovx_spacing.dart';

class PointsReturnRequestScreen extends StatefulWidget {
  final String partnerId;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) onSubmit;
  const PointsReturnRequestScreen({
    super.key,
    required this.partnerId,
    required this.onSubmit,
  });
  @override
  State<PointsReturnRequestScreen> createState() =>
      _PointsReturnRequestScreenState();
}

class _PointsReturnRequestScreenState extends State<PointsReturnRequestScreen> {
  final amount = TextEditingController();
  final reason = TextEditingController();
  Map<String, dynamic>? pending;
  bool busy = false;
  String error = '';
  @override
  void dispose() {
    amount.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (pending == null) {
      var raw = amount.text.trim();
      const ar = '٠١٢٣٤٥٦٧٨٩', fa = '۰۱۲۳۴۵۶۷۸۹';
      for (var i = 0; i < 10; i++) {
        raw = raw.replaceAll(ar[i], '$i').replaceAll(fa[i], '$i');
      }
      final points = int.tryParse(raw);
      if (points == null ||
          points < 1 ||
          points > 1000000000 ||
          reason.text.trim().length < 4) {
        setState(() => error = 'أدخل عدد نقاط صحيحًا وسبب الاسترجاع.');
        return;
      }
      final rand = Random.secure();
      pending = {
        'action': 'request_return',
        'partner_id': widget.partnerId,
        'points': points,
        'reason': reason.text.trim(),
        'request_key':
            'return-${List.generate(24, (_) => rand.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}',
      };
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.onSubmit(pending!);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'تعذر تأكيد الطلب. تحقق من الرصيد ثم أعد المحاولة؛ الطلب السابق لا يتكرر.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('استرجاع رصيد نقاط الشريك')),
    body: ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        const Text(
          'استرجاع النقاط غير المستخدمة من محفظة الشريك إلى الإدارة. لا يشمل نقاط الزبائن، ولا يعني استرداد مبلغ نقدي.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: amount,
          enabled: !busy && pending == null,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'عدد النقاط المطلوب استرجاعها',
          ),
        ),
        TextField(
          controller: reason,
          enabled: !busy && pending == null,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'سبب الاسترجاع'),
        ),
        const Text(
          'يبقى الرصيد كما هو حتى تراجع الإدارة الطلب وتعتمده. عند الاعتماد يجب أن يكون الرصيد كافيًا.',
        ),
        if (error.isNotEmpty)
          Text(error, style: const TextStyle(color: Colors.red)),
        FilledButton(
          onPressed: busy ? null : submit,
          child: Text(
            busy
                ? 'جارٍ الإرسال…'
                : pending == null
                ? 'إرسال طلب الاسترجاع'
                : 'إعادة المحاولة بنفس الطلب',
          ),
        ),
      ],
    ),
  );
}
