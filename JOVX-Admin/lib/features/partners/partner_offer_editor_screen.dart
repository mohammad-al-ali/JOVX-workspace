import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';

class PartnerOfferEditorScreen extends StatefulWidget {
  final AdminRepository repository;
  final String partnerId;
  final List<Map<String, dynamic>> branches;
  final Map<String, dynamic>? offer;

  const PartnerOfferEditorScreen({
    super.key,
    required this.repository,
    required this.partnerId,
    required this.branches,
    this.offer,
  });

  @override
  State<PartnerOfferEditorScreen> createState() => _PartnerOfferEditorScreenState();
}

class _PartnerOfferEditorScreenState extends State<PartnerOfferEditorScreen> {
  late final TextEditingController name;
  late final TextEditingController discount;
  late final TextEditingController minBill;
  late final TextEditingController maxDiscount;
  late final TextEditingController usageLimit;
  late String branchId;
  late bool active;
  late bool allPlans;
  DateTime? startsAt;
  DateTime? endsAt;
  bool saving = false;

  bool get editing => widget.offer != null;

  @override
  void initState() {
    super.initState();
    final offer = widget.offer ?? const <String, dynamic>{};
    name = TextEditingController(text: s(offer['name']));
    discount = TextEditingController(
      text: editing ? (d(offer['discount_bps']) / 100).toStringAsFixed(0) : '10',
    );
    minBill = TextEditingController(text: editing ? moneyInput(offer['min_bill_syp']) : '0');
    maxDiscount = TextEditingController(
      text: offer['max_discount_syp'] == null ? '' : moneyInput(offer['max_discount_syp']),
    );
    usageLimit = TextEditingController(
      text: offer['usage_limit_per_member'] == null ? '' : '${i(offer['usage_limit_per_member'])}',
    );
    branchId = s(offer['branch_id']);
    active = editing ? b(offer['active']) : true;
    final plans = (offer['eligible_plan_codes'] as List? ?? const []).map((e) => '$e').toList();
    allPlans = plans.isEmpty;
    startsAt = DateTime.tryParse(s(offer['starts_at']))?.toLocal();
    endsAt = DateTime.tryParse(s(offer['ends_at']))?.toLocal();
  }

  @override
  void dispose() {
    name.dispose();
    discount.dispose();
    minBill.dispose();
    maxDiscount.dispose();
    usageLimit.dispose();
    super.dispose();
  }

  Future<void> pickStart() async {
    final initial = startsAt ?? DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      helpText: 'تاريخ بداية العرض',
    );
    if (value == null || !mounted) return;
    setState(() => startsAt = DateTime(value.year, value.month, value.day));
  }

  Future<void> pickEnd() async {
    final initial = endsAt ?? startsAt ?? DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      helpText: 'تاريخ نهاية العرض',
    );
    if (value == null || !mounted) return;
    setState(() => endsAt = DateTime(value.year, value.month, value.day, 23, 59, 59));
  }

  Future<void> save() async {
    if (saving) return;
    final offerName = name.text.trim();
    final discountValue = double.tryParse(discount.text.trim());
    final minBillValue = parseMoney(minBill.text.trim());
    final maxDiscountValue = maxDiscount.text.trim().isEmpty
        ? null
        : parseMoney(maxDiscount.text.trim());
    final usageValue = usageLimit.text.trim().isEmpty
        ? null
        : int.tryParse(usageLimit.text.trim());

    if (offerName.length < 2) {
      showAdminSnack(context, 'اكتب اسم عرض واضح.', error: true);
      return;
    }
    if (discountValue == null || discountValue < 0 || discountValue > 100) {
      showAdminSnack(context, 'الخصم يجب أن يكون بين 0 و100%.', error: true);
      return;
    }
    if (minBillValue == null || minBillValue < 0) {
      showAdminSnack(context, 'الحد الأدنى للفاتورة غير صالح.', error: true);
      return;
    }
    if (maxDiscount.text.trim().isNotEmpty && (maxDiscountValue == null || maxDiscountValue < 0)) {
      showAdminSnack(context, 'الحد الأقصى للخصم غير صالح.', error: true);
      return;
    }
    if (usageLimit.text.trim().isNotEmpty && (usageValue == null || usageValue < 1)) {
      showAdminSnack(context, 'عدد مرات الاستخدام يجب أن يكون 1 أو أكثر.', error: true);
      return;
    }
    if (startsAt != null && endsAt != null && !endsAt!.isAfter(startsAt!)) {
      showAdminSnack(context, 'تاريخ النهاية يجب أن يكون بعد البداية.', error: true);
      return;
    }

    setState(() => saving = true);
    try {
      final plans = allPlans ? const <String>[] : const <String>['platinum'];
      if (editing) {
        final old = widget.offer!;
        await widget.repository.updateOffer(
          s(old['id']),
          i(old['version'], 1),
          name: offerName,
          discount: discountValue,
          branchId: branchId.isEmpty ? null : branchId,
          clearBranch: branchId.isEmpty,
          minBill: minBillValue,
          maxDiscount: maxDiscountValue,
          clearMaxDiscount: maxDiscountValue == null,
          startsAt: startsAt,
          endsAt: endsAt,
          clearStartsAt: startsAt == null,
          clearEndsAt: endsAt == null,
          usageLimitPerMember: usageValue,
          clearUsageLimit: usageValue == null,
          eligiblePlanCodes: plans,
          active: active,
        );
      } else {
        await widget.repository.createOffer(
          widget.partnerId,
          name: offerName,
          discount: discountValue,
          branchId: branchId.isEmpty ? null : branchId,
          minBill: minBillValue,
          maxDiscount: maxDiscountValue,
          startsAt: startsAt,
          endsAt: endsAt,
          usageLimitPerMember: usageValue,
          eligiblePlanCodes: plans,
          active: active,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'تعديل العرض' : 'عرض جديد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'اسم العرض',
              hintText: 'مثال: خصم خاص على الفاتورة',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: discount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'نسبة الخصم %'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: branchId,
            decoration: const InputDecoration(labelText: 'الفرع'),
            items: [
              const DropdownMenuItem(value: '', child: Text('كل الفروع')),
              ...widget.branches.map(
                (branch) => DropdownMenuItem(
                  value: s(branch['id']),
                  child: Text(s(branch['name'], 'فرع')),
                ),
              ),
            ],
            onChanged: (value) => setState(() => branchId = value ?? ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: minBill,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'الحد الأدنى للفاتورة',
              suffixText: 'ل.س',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: maxDiscount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'أقصى قيمة خصم - اختياري',
              suffixText: 'ل.س',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: usageLimit,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'مرات الاستخدام لكل عضو - اختياري',
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('مدة العرض', style: TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: pickStart,
                          icon: const Icon(Icons.event_available_outlined),
                          label: Text(startsAt == null ? 'بداية فورية' : dateText(startsAt!.toIso8601String())),
                        ),
                      ),
                      if (startsAt != null)
                        IconButton(
                          tooltip: 'إزالة البداية',
                          onPressed: () => setState(() => startsAt = null),
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: pickEnd,
                          icon: const Icon(Icons.event_busy_outlined),
                          label: Text(endsAt == null ? 'بدون تاريخ انتهاء' : dateText(endsAt!.toIso8601String())),
                        ),
                      ),
                      if (endsAt != null)
                        IconButton(
                          tooltip: 'إزالة النهاية',
                          onPressed: () => setState(() => endsAt = null),
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            value: allPlans,
            onChanged: (value) => setState(() => allPlans = value),
            title: const Text('كل خطط العضوية'),
            subtitle: Text(allPlans ? 'يشمل الخطط الحالية والمستقبلية' : 'العضوية البلاتينية فقط'),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            value: active,
            onChanged: (value) => setState(() => active = value),
            title: const Text('العرض مفعّل'),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: saving ? null : save,
            icon: saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_outlined),
            label: Text(editing ? 'حفظ التعديلات' : 'إنشاء العرض'),
          ),
        ],
      ),
    );
  }
}
