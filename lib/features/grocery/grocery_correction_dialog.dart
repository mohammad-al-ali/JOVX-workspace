import 'package:flutter/material.dart';

/// Keeps entered values on errors and blocks duplicate submissions.
class GroceryCorrectionDialog extends StatefulWidget {
  const GroceryCorrectionDialog({super.key, required this.title, required this.explanation,
    required this.onSave, this.currentQuantity, this.reservedQuantity = 0});
  final String title;
  final String explanation;
  final double? currentQuantity;
  final double reservedQuantity;
  final Future<void> Function(String reason, double? quantity) onSave;
  @override
  State<GroceryCorrectionDialog> createState() => _GroceryCorrectionDialogState();
}
class _GroceryCorrectionDialogState extends State<GroceryCorrectionDialog> {
  final _form = GlobalKey<FormState>();
  String _reason = '';
  String _quantity = '';
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _quantity = widget.currentQuantity?.toString() ?? '';
  }
  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      await widget.onSave(_reason.trim(), widget.currentQuantity == null ? null : double.parse(_quantity.trim()));
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'تعذر التأكيد. قد تكون الكمية أو حالة الأمر تغيّرت. أغلق النافذة وحدّث القائمة للتحقق قبل إعادة المحاولة.';
        });
      }
    }
  }
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(width: 460, child: SingleChildScrollView(
        child: Form(key: _form, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(widget.explanation),
          if (widget.currentQuantity != null) ...[
            const SizedBox(height: 16),
            Text('رصيد الدفعة: ${widget.currentQuantity} · المحجوز: ${widget.reservedQuantity}'),
            TextFormField(
              initialValue: _quantity, enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'الرصيد الصحيح لهذه الدفعة', helperText: 'لتصفير الدفعة أدخل 0. لا يمكن النزول تحت المحجوز.'),
              onChanged: (v) => _quantity = v,
              validator: (v) {
                final q = double.tryParse((v ?? '').trim());
                if (q == null || !q.isFinite || q < 0 || q < widget.reservedQuantity) return 'أدخل كمية صحيحة لا تقل عن المحجوز.';
                if ((q * 1000 - (q * 1000).round()).abs() > 0.000001) return 'الحد الأقصى 3 منازل عشرية.';
                return null;
              },
            ),
          ],
          const SizedBox(height: 16),
          TextFormField(enabled: !_saving, minLines: 2, maxLines: 3,
            decoration: const InputDecoration(labelText: 'السبب (إلزامي)'),
            onChanged: (v) => _reason = v,
            validator: (v) => (v ?? '').trim().length < 3 ? 'اكتب سبب العملية.' : null),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ])),
      )),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context, false), child: const Text('رجوع')),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'جارٍ الحفظ…' : 'تأكيد')),
      ],
    ),
  );
}
