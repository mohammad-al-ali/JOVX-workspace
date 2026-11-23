import 'package:flutter/material.dart';
import '../utils/jovx_week.dart';

/// Uses the same expandable weekly cards and Syria dates as points history.
List<Widget> orderWeekCards<T>({
  required List<T> orders,
  required DateTime? Function(T) dateOf,
  required Widget Function(T) buildOrder,
  required String storageKey,
}) {
  final sorted = List<T>.of(orders)..sort((a, b) =>
    (dateOf(b)?.millisecondsSinceEpoch ?? 0)
      .compareTo(dateOf(a)?.millisecondsSinceEpoch ?? 0));
  final groups = <DateTime?, List<T>>{};
  for (final order in sorted) {
    final timestamp = dateOf(order);
    DateTime? start;
    if (timestamp != null) {
      start = jovxWeekStart(timestamp);
    }
    (groups[start] ??= []).add(order);
  }
  String date(DateTime value) => '${value.day}/${value.month}/${value.year}';
  return groups.entries.map((group) {
    final start = group.key;
    final label = start == null ? 'طلبات بدون تاريخ' :
      '${date(start)} — ${date(start.add(const Duration(days: 6)))}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        key: PageStorageKey('$storageKey-${start?.toIso8601String()}'),
        initiallyExpanded: start == groups.keys.first,
        leading: const Icon(Icons.date_range_outlined),
        title: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        subtitle: Text('${group.value.length} طلب معروض'),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 8),
        children: group.value.map((order) => Padding(
          padding: const EdgeInsets.only(bottom: 10), child: buildOrder(order),
        )).toList(),
      ),
    );
  }).toList();
}

