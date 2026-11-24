import '../../core/utils/admin_week.dart';
import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';

/// Saturday–Friday report; the server owns the time zone and full-period totals.
class GroceryWeeklyRegister extends StatefulWidget {
  final AdminRepository repository;
  final Object refreshToken;
  final String initialKind;
  const GroceryWeeklyRegister({super.key, required this.repository, required this.refreshToken, this.initialKind = 'all'});
  @override
  State<GroceryWeeklyRegister> createState() => _GroceryWeeklyRegisterState();
}

class _GroceryWeeklyRegisterState extends State<GroceryWeeklyRegister> {
  Map<String, dynamic> report = {};
  List<Map<String, dynamic>> movements = [];
  String kind = 'all';
  String? week;
  bool busy = false;
  String? error;
  int generation = 0;
  static const labels = {
    'all': 'الكل', 'receipt': 'إدخال بضاعة', 'reservation': 'حجز طلب',
    'release': 'إلغاء حجز', 'delivery': 'توصيل طلب', 'damage': 'تالف وهدر',
    'return': 'مرتجع للمصدر', 'correction': 'تصحيح كمية', 'other': 'أخرى',
  };
  static List<Map<String, dynamic>> rows(dynamic value) => value is List
      ? value.map((e) => Map<String, dynamic>.from(e as Map)).toList() : [];
  static String qty(dynamic value) => (num.tryParse('$value') ?? 0).toString().replaceFirst(RegExp(r'\.0+$'), '');
  static String unit(dynamic code) => const {'piece': 'حبة', 'bundle': 'ربطة', 'pack': 'باكيت', 'bottle': 'عبوة', 'box': 'صندوق', 'kg': 'كغ', 'g': 'غرام', 'liter': 'ليتر', 'ml': 'مل', 'tray': 'طبق'}['$code'] ?? '$code';
  static String date(String value) => value.split('T').first;

  @override
  void initState() { super.initState(); kind = widget.initialKind; load(); }
  @override
  void didUpdateWidget(covariant GroceryWeeklyRegister oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.refreshToken, widget.refreshToken)) load();
  }
  Future<void> load({bool more = false}) async {
    final ticket = ++generation;
    setState(() { busy = true; error = null; });
    try {
      final result = await widget.repository.groceryWeeklyRegister(
        weekStart: week, kind: kind, offset: more ? movements.length : 0);
      if (!mounted || ticket != generation) return;
      setState(() {
        report = result;
        week = result['week_start'] as String?;
        final next = rows(result['movements']);
        movements = more ? [...movements, ...next] : next;
      });
    } catch (_) {
      if (mounted && ticket == generation) setState(() => error = 'تعذر تحميل السجل. أعد المحاولة.');
    } finally {
      if (mounted && ticket == generation) setState(() => busy = false);
    }
  }
  void changeWeek(int days) {
    final current = DateTime.tryParse(week ?? '');
    if (current == null) return;
    week = date(current.add(Duration(days: days)).toIso8601String());
    report = {}; movements = [];
    load();
  }
  String movementLabel(Map<String, dynamic> movement) {
    if (movement['kind'] == 'damage') {
      return switch (movement['movement_type']) {
        'expired' => 'منتهي الصلاحية', 'damaged' => 'تالف', _ => 'هدر',
      };
    }
    return labels['${movement['kind']}'] ?? 'حركة مخزون';
  }
  String movementDate(dynamic raw) {
    final value = AdminWeek.localDateTime(raw);
    if (value == null) return '';
    return '${date(value.toIso8601String())} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }
  @override
  Widget build(BuildContext context) {
    final summary = rows(report['summary']);
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('السجل الأسبوعي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (report.isNotEmpty) Text('${report['week_start']} — ${report['week_end']}\nالسبت إلى الجمعة · توقيت سوريا'),
        Wrap(alignment: WrapAlignment.spaceBetween, children: [
          TextButton(onPressed: busy || week == null ? null : () => changeWeek(-7), child: const Text('الأسبوع السابق')),
          TextButton(onPressed: busy || report.isEmpty || report['current_week'] == true ? null : () => changeWeek(7), child: const Text('التالي')),
        ]),
        if (busy) const LinearProgressIndicator(),
        if (error != null) ...[
          Text(error!, style: const TextStyle(color: AdminPalette.danger)),
          TextButton(onPressed: busy ? null : () => load(), child: const Text('إعادة المحاولة')),
        ],
        if (report.isNotEmpty) ...[
          ExpansionTile(tilePadding: EdgeInsets.zero, title: const Text('جرد المنتجات خلال الأسبوع'),
            subtitle: Text(report['current_week'] == true ? 'رصيد الأسبوع حتى الآن' : 'رصيد نهاية الأسبوع'),
            children: [
              if (summary.isEmpty) const Text('لا توجد منتجات في هذه الفترة.'),
              ...summary.map((row) => ListTile(contentPadding: EdgeInsets.zero,
                title: Text('${row['name_ar']} · ${unit(row['unit_code'])}'),
                subtitle: Text('بداية الأسبوع: ${qty(row['opening'])}\nالوارد: ${qty(row['incoming'])} · الخارج: ${qty(row['outgoing'])}\nنهاية الفترة: ${qty(row['closing'])} · المحجوز: ${qty(row['reserved'])}'),
                isThreeLine: true)),
            ]),
          ExpansionTile(tilePadding: EdgeInsets.zero, title: const Text('حركات الأسبوع'), children: [
          const Text('الحجز يغيّر المتاح للبيع، ولا ينقص الكمية الموجودة.'),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 4, children: labels.entries.map((entry) => ChoiceChip(
            label: Text(entry.value), selected: kind == entry.key,
            onSelected: busy ? null : (_) { kind = entry.key; movements = []; load(); },
          )).toList()),
          if (!busy && movements.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد حركات ضمن هذا التصنيف في الأسبوع المحدد.')),
          ...movements.map((m) => ListTile(contentPadding: EdgeInsets.zero,
            title: Text('${movementLabel(m)} · ${m['name_ar']}'),
            subtitle: Text('الكمية: ${qty(m['quantity'])} ${unit(m['unit_code'])}\nالموجود: ${qty(m['on_hand_before'])} → ${qty(m['on_hand_after'])}\nالمحجوز: ${qty(m['reserved_before'])} → ${qty(m['reserved_after'])}\n${movementDate(m['created_at'])}${m['reason'] == null ? '' : '\n${m['reason']}'}'))),
          if (report['has_more'] == true) TextButton(onPressed: busy ? null : () => load(more: true), child: const Text('عرض المزيد')),
          ]),
        ],
      ],
    )));
  }
}
