import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';

class ActivationCodesScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool embedded;
  const ActivationCodesScreen({super.key, required this.repository, this.embedded = false});
  @override
  State<ActivationCodesScreen> createState() => _ActivationCodesScreenState();
}

class _ActivationCodesScreenState extends State<ActivationCodesScreen> {
  List<Map<String, dynamic>> rows = const [];
  bool loading = true;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      rows = mapList((await widget.repository.activationCodes())['rows']);
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }
  Future<void> create() async {
    final phone = TextEditingController();
    final hours = TextEditingController(text: '168');
    final note = TextEditingController();
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إصدار كود عضو'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'الهاتف - اختياري')),
          const SizedBox(height: 10),
          TextField(controller: hours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الصلاحية بالساعات')),
          const SizedBox(height: 10),
          TextField(controller: note, decoration: const InputDecoration(labelText: 'ملاحظة')),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إنشاء'))],
      ),
    );
    if (approved != true) return;
    try {
      final result = await widget.repository.createActivationCode(phone: phone.text, hours: int.tryParse(hours.text) ?? 168, note: note.text);
      if (!mounted) return;
      final code = s(result['activation_code']);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('كود التفعيل'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SelectableText(code, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            const Text('هذا الكود يظهر الآن فقط. انسخه قبل الإغلاق.'),
          ]),
          actions: [TextButton.icon(onPressed: () async { await Clipboard.setData(ClipboardData(text: code)); }, icon: const Icon(Icons.copy), label: const Text('نسخ')), FilledButton(onPressed: () => Navigator.pop(context), child: const Text('تم الحفظ'))],
        ),
      );
      await load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnack(context, adminErrorText(e), error: true);
    }
  }
  @override
  Widget build(BuildContext context) {
    final content = loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: load,
            child: rows.isEmpty
                ? ListView(children: const [EmptyState('لا توجد أكواد')])
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(s(row['plan_code'], 'platinum'), style: const TextStyle(fontWeight: FontWeight.w900)),
                          subtitle: Text('الهاتف: ${s(row['expected_phone'], 'غير مقيّد')}\nينتهي: ${dateTimeText(row['expires_at'])}'),
                          trailing: AdminStatusChip(s(row['status'])),
                        ),
                      );
                    },
                  ),
          );

    if (!widget.embedded) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('أكواد الأعضاء'),
          actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh))],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: create,
          icon: const Icon(Icons.add),
          label: const Text('كود جديد'),
        ),
        body: content,
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: create,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('كود جديد'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'تحديث',
                onPressed: load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}
