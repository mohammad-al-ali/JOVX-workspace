import 'package:flutter/material.dart';
import '../utils/jovx_week.dart';

/// Saturday–Friday, Syria time, matching the server's Asia/Damascus window.
class OrderWeekSelector extends StatelessWidget {
  final int offset;
  final bool busy;
  final bool showActiveOrdersHint;
  final ValueChanged<int> onChanged;
  const OrderWeekSelector({super.key, required this.offset, required this.onChanged, this.busy = false, this.showActiveOrdersHint = true});

  @override
  Widget build(BuildContext context) {
    final start = jovxWeekStart(DateTime.now(), offset: offset);
    final end = start.add(const Duration(days: 6));
    String date(DateTime d) => '${d.day}/${d.month}/${d.year}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(children: [
        // chevron_left / chevron_right face the start / the end: Flutter mirrors them in RTL.
        Row(children: [
          IconButton(tooltip: 'الأسبوع السابق', onPressed: busy || offset >= 5200 ? null : () => onChanged(offset + 1), icon: const Icon(Icons.chevron_left)),
          Expanded(child: Column(children: [
            Text(offset == 0 ? 'هذا الأسبوع · السبت إلى الجمعة' : 'سجل الأسبوع · السبت إلى الجمعة', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${date(start)} — ${date(end)}', textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.bodySmall),
          ])),
          IconButton(tooltip: 'الأسبوع التالي', onPressed: busy || offset == 0 ? null : () => onChanged(offset - 1), icon: const Icon(Icons.chevron_right)),
        ]),
        if (offset == 0 && showActiveOrdersHint) Text('يشمل الطلبات السابقة التي لم تكتمل بعد', style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}

