import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';

class PartnerStaffEditorScreen extends StatefulWidget {
  final AdminRepository repository;
  final Map<String, dynamic> staff;
  final List<Map<String, dynamic>> branches;
  final bool canManageAssignment;
  final bool canChangePhone;
  final bool canSetActive;
  final bool canResetPin;

  const PartnerStaffEditorScreen({
    super.key,
    required this.repository,
    required this.staff,
    required this.branches,
    this.canManageAssignment = false,
    this.canChangePhone = false,
    this.canSetActive = false,
    this.canResetPin = false,
  });

  @override
  State<PartnerStaffEditorScreen> createState() => _PartnerStaffEditorScreenState();
}

class _PartnerStaffEditorScreenState extends State<PartnerStaffEditorScreen> {
  late String role;
  late String branchId;
  late bool active;
  late final TextEditingController phone;
  bool saving = false;

  Map<String, dynamic> get profile => mapOf(widget.staff['profile']);
  Map<String, dynamic> get account => mapOf(widget.staff['auth_account']);

  @override
  void initState() {
    super.initState();
    role = s(widget.staff['role'], 'cashier');
    branchId = s(widget.staff['branch_id']);
    active = b(widget.staff['active']);
    phone = TextEditingController(
      text: s(account['normalized_phone'], s(profile['phone'])),
    );
  }

  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  String _roleLabel(String value) => switch (value) {
        'owner' => 'مالك',
        'manager' => 'مدير',
        'cashier' => 'كاشير',
        _ => value,
      };

  bool _weakPin(String value) {
    if (RegExp(r'^(\d)\1{5}$').hasMatch(value)) return true;
    return const {
      '123456', '654321', '000000', '111111', '222222', '333333',
      '444444', '555555', '666666', '777777', '888888', '999999',
    }.contains(value);
  }

  String _newPin() {
    final random = Random.secure();
    while (true) {
      final value = (100000 + random.nextInt(900000)).toString();
      if (!_weakPin(value)) return value;
    }
  }

  Future<void> saveAssignment() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.repository.updateStaffAssignment(
        s(widget.staff['id']),
        role: role,
        branchId: branchId.isEmpty ? null : branchId,
      );
      if (!mounted) return;
      showAdminSnack(context, 'تم تحديث دور الموظف والفرع.');
      Navigator.pop(context, true);
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> updatePhone() async {
    final next = phone.text.trim();
    final current = s(account['normalized_phone'], s(profile['phone']));
    if (next == current) {
      showAdminSnack(context, 'رقم الدخول لم يتغير.');
      return;
    }
    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('تغيير رقم دخول الموظف؟'),
            content: Text(
              'سيستخدم الموظف الرقم الجديد للدخول إلى حساب الشريك:\n\n$next',
              textDirection: TextDirection.rtl,
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('تغيير الرقم')),
            ],
          ),
        ) ??
        false;
    if (!confirm || !mounted) return;
    setState(() => saving = true);
    try {
      await widget.repository.updateStaffPhone(s(widget.staff['id']), next);
      if (!mounted) return;
      showAdminSnack(context, 'تم تغيير رقم الدخول.');
      Navigator.pop(context, true);
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> setActive(bool value) async {
    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(value ? 'تفعيل الموظف؟' : 'تعطيل الموظف؟'),
            content: Text(
              value
                  ? 'سيعود الموظف لاستخدام صلاحياته ضمن الشريك.'
                  : 'سيتم منع الموظف من تنفيذ عمليات الشريك. لا نحذف سجله أو عملياته السابقة.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(value ? 'تفعيل' : 'تعطيل')),
            ],
          ),
        ) ??
        false;
    if (!confirm || !mounted) return;
    setState(() => saving = true);
    try {
      await widget.repository.setStaffActive(s(widget.staff['id']), value);
      if (!mounted) return;
      setState(() => active = value);
      showAdminSnack(context, value ? 'تم تفعيل الموظف.' : 'تم تعطيل الموظف.');
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> resetPin() async {
    final pin = TextEditingController(text: _newPin());
    final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('إعادة تعيين PIN'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('سيصبح هذا PIN مؤقتًا وسيُطلب من الموظف تغييره عند أول دخول جديد.'),
                const SizedBox(height: 12),
                TextField(
                  controller: pin,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'PIN مؤقت',
                    suffixIcon: IconButton(
                      tooltip: 'توليد PIN جديد',
                      onPressed: () => pin.text = _newPin(),
                      icon: const Icon(Icons.casino_outlined),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إعادة التعيين')),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) {
      pin.dispose();
      return;
    }
    final value = pin.text.trim();
    pin.dispose();
    if (!RegExp(r'^\d{6}$').hasMatch(value) || _weakPin(value)) {
      showAdminSnack(context, 'PIN يجب أن يكون 6 أرقام وغير ضعيف.', error: true);
      return;
    }

    setState(() => saving = true);
    try {
      final result = await widget.repository.resetStaffPin(s(widget.staff['id']), value);
      if (!mounted) return;
      final returned = s(result['temporary_pin'], value);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('PIN المؤقت الجديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('أرسله للموظف. سيُطلب منه تغييره بعد تسجيل الدخول.'),
              const SizedBox(height: 14),
              SelectableText(
                returned,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: returned)),
              icon: const Icon(Icons.copy),
              label: const Text('نسخ'),
            ),
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('تم')),
          ],
        ),
      );
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = s(profile['full_name'], 'موظف شريك');
    final lastLogin = dateTimeText(account['last_login_at']);
    final lockedUntil = s(account['locked_until']);

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text(name.isEmpty ? '?' : name.substring(0, 1)),
              ),
              title: Text(name, style: const TextStyle(fontWeight: FontWeight.w900)),
              subtitle: Text('${_roleLabel(role)} · آخر دخول: $lastLogin'),
              trailing: AdminStatusChip(active ? 'active' : 'suspended'),
            ),
          ),
          const SizedBox(height: 12),
          if (!widget.canManageAssignment || !widget.canChangePhone || !widget.canSetActive) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'بعض أدوات هذا الموظف مقفلة حسب صلاحية حساب الإدارة الحالي.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          DropdownButtonFormField<String>(
            initialValue: role,
            decoration: const InputDecoration(labelText: 'الدور'),
            items: const [
              DropdownMenuItem(value: 'owner', child: Text('مالك')),
              DropdownMenuItem(value: 'manager', child: Text('مدير')),
              DropdownMenuItem(value: 'cashier', child: Text('كاشير')),
            ],
            onChanged: saving || !widget.canManageAssignment ? null : (value) => setState(() => role = value ?? role),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: branchId,
            decoration: const InputDecoration(labelText: 'الفرع'),
            items: [
              const DropdownMenuItem(value: '', child: Text('كل الفروع / بدون تحديد')),
              ...widget.branches.map(
                (branch) => DropdownMenuItem(
                  value: s(branch['id']),
                  child: Text(s(branch['name'], 'فرع')),
                ),
              ),
            ],
            onChanged: saving || !widget.canManageAssignment ? null : (value) => setState(() => branchId = value ?? ''),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: saving || !widget.canManageAssignment ? null : saveAssignment,
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: const Text('حفظ الدور والفرع'),
          ),
          const SizedBox(height: 18),
          const Divider(),
          const SizedBox(height: 10),
          TextField(
            controller: phone,
            readOnly: !widget.canChangePhone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'رقم دخول الموظف',
              helperText: 'هذا الرقم يستخدم لتسجيل الدخول إلى بوابة الشريك.',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: saving || !widget.canChangePhone ? null : updatePhone,
            icon: const Icon(Icons.phone_android_outlined),
            label: const Text('تغيير رقم الدخول'),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('أمان الحساب', style: TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text('حالة الدخول: ${statusArabic(s(account['status'], 'active'))}'),
                  if (lockedUntil.isNotEmpty) Text('القفل حتى: ${dateTimeText(lockedUntil)}'),
                  const SizedBox(height: 10),
                  if (widget.canResetPin)
                    OutlinedButton.icon(
                      onPressed: saving ? null : resetPin,
                      icon: const Icon(Icons.password_outlined),
                      label: const Text('إعادة تعيين PIN مؤقت'),
                    )
                  else
                    const Text(
                      'إعادة تعيين PIN متاحة للمدير العام فقط.',
                      style: TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: saving || !widget.canSetActive ? null : () => setActive(!active),
            icon: Icon(active ? Icons.person_off_outlined : Icons.person_outline),
            label: Text(active ? 'تعطيل الموظف' : 'تفعيل الموظف'),
          ),
        ],
      ),
    );
  }
}
