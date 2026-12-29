import 'package:flutter/material.dart';
import '../../core/utils/admin_numbers.dart';

/// Owns form state until the dialog route is actually unmounted.
/// Failed saves keep the entered values available for correction/retry.
class GrocerySetupDialog extends StatefulWidget {
  final bool pickup;
  final List<String> existingCategoryNames;
  final Map<String, dynamic> initial;
  final Future<void> Function(Map<String, dynamic>) onSave;

  const GrocerySetupDialog({
    super.key,
    required this.pickup,
    this.existingCategoryNames = const [],
    this.initial = const {},
    required this.onSave,
  });

  @override
  State<GrocerySetupDialog> createState() => _GrocerySetupDialogState();
}

class _GrocerySetupDialogState extends State<GrocerySetupDialog> {
  final form = GlobalKey<FormState>();
  late final Map<String, dynamic> values = Map.of(widget.initial);
  late final String categoryCode = 'category_${DateTime.now().microsecondsSinceEpoch}';
  bool saving = false;
  String? error;

  Widget field(String key, String label, {bool coordinate = false, bool phone = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        key: ValueKey(key),
        initialValue: '${values[key] ?? ''}',
        enabled: !saving,
        decoration: InputDecoration(labelText: label),
        textDirection: coordinate ? TextDirection.ltr : null,
        inputFormatters: coordinate ? const [AdminDecimalInputFormatter(signed: true)] : null,
        keyboardType: coordinate
            ? const TextInputType.numberWithOptions(decimal: true, signed: true)
            : phone ? TextInputType.phone : TextInputType.text,
        onSaved: (value) => values[key] = value!.trim(),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (text.isEmpty) return 'هذا الحقل مطلوب';
          if (!widget.pickup && widget.existingCategoryNames.any((name) => name.trim() == text)) {
            return 'هذا التصنيف موجود بالفعل؛ اختره عند إضافة المنتج';
          }
          if (!widget.pickup && text.length > 120) return 'الحد الأقصى 120 حرفًا';
          if (coordinate) {
            final number = double.tryParse(text);
            final limit = key == 'latitude' ? 90 : 180;
            if (number == null || !number.isFinite || number.abs() > limit) {
              return 'أدخل إحداثيات صحيحة';
            }
          }
          return null;
        },
      ),
    );
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    form.currentState!.save();
    final payload = Map<String, dynamic>.of(values);
    if (widget.pickup) {
      payload['latitude'] = double.parse(values['latitude'] as String);
      payload['longitude'] = double.parse(values['longitude'] as String);
    } else {
      payload['code'] = categoryCode;
    }
    setState(() { saving = true; error = null; });
    try {
      await widget.onSave(payload);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = 'تعذر الحفظ. بقيت البيانات هنا؛ تحقق من الاتصال ثم حاول مجددًا.';
      });
      return;
    }
    if (!mounted) return;
    setState(() => saving = false);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        title: Text(widget.pickup ? 'نقطة استلام دكان الحارة' : 'إضافة تصنيف لدكان الحارة'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Form(
              key: form,
              // An error left by a save attempt goes as soon as the field is fixed.
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.pickup) ...[
                    field('name', 'اسم نقطة الاستلام'),
                    field('phone', 'هاتف الدكان', phone: true),
                    field('city', 'المدينة'),
                    field('area', 'الحي / المنطقة'),
                    field('street', 'العنوان / الشارع'),
                    field('latitude', 'خط العرض — Latitude', coordinate: true),
                    field('longitude', 'خط الطول — Longitude', coordinate: true),
                    const Text('هذه نقطة استلام المندوب للطلبات من الدكان.'),
                  ] else ...[
                    field('name_ar', 'اسم التصنيف'),
                    const Text('مثال: مواد غذائية، مشروبات، منظفات'),
                  ],
                  if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: saving ? null : () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          FilledButton(onPressed: saving ? null : save, child: Text(saving ? 'جارٍ الحفظ…' : 'حفظ')),
        ],
      ),
    );
  }
}
