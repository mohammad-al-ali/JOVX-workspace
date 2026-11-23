import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';
import '../core/utils/admin_week.dart';

/// Weekly cards embedded in an existing scroll view.
class AdminWeeklyRecords extends StatelessWidget {
  final List<Map<String, dynamic>> rows;
  final List<String> dateFields;
  final Widget Function(Map<String, dynamic>) recordBuilder;
  final bool Function(Map<String, dynamic>)? needsAction;
  final String storageKey;
  final bool grouped;

  const AdminWeeklyRecords({
    super.key,
    required this.rows,
    required this.recordBuilder,
    required this.storageKey,
    this.grouped = true,
    this.dateFields = const ['created_at'],
    this.needsAction,
  });

  @override
  Widget build(BuildContext context) {
    if (!grouped) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows.map(recordBuilder).toList());
    final groups = groupAdminWeeks(rows, dateFields: dateFields);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < groups.length; index++)
          _WeeklyCard(
            key: ValueKey('$storageKey:${groups[index].id}'),
            group: groups[index],
            rows: rows,
            initiallyExpanded: index == 0,
            needsAction: needsAction,
            storageKey: storageKey,
            recordBuilder: (rowIndex) => recordBuilder(rows[rowIndex]),
          ),
      ],
    );
  }
}

/// Scrollable weekly register, preserving each screen's existing row actions.
class AdminWeeklyList extends StatelessWidget {
  final List<Map<String, dynamic>> rows;
  final List<String> dateFields;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry? padding;
  final bool Function(Map<String, dynamic>)? needsAction;
  final String storageKey;
  final bool grouped;

  const AdminWeeklyList({
    super.key,
    required this.rows,
    required this.itemBuilder,
    required this.storageKey,
    this.grouped = true,
    this.padding,
    this.dateFields = const ['created_at'],
    this.needsAction,
  });

  @override
  Widget build(BuildContext context) {
    if (!grouped) return ListView.builder(physics: const AlwaysScrollableScrollPhysics(), padding: padding, itemCount: rows.length, itemBuilder: itemBuilder);
    final groups = groupAdminWeeks(rows, dateFields: dateFields);
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      itemCount: groups.length,
      itemBuilder: (context, index) => _WeeklyCard(
        key: ValueKey('$storageKey:${groups[index].id}'),
        group: groups[index],
        rows: rows,
        initiallyExpanded: index == 0,
        needsAction: needsAction,
        storageKey: storageKey,
        recordBuilder: (rowIndex) => itemBuilder(context, rowIndex),
      ),
    );
  }
}

class _WeeklyCard extends StatefulWidget {
  final AdminWeekGroup group;
  final List<Map<String, dynamic>> rows;
  final bool initiallyExpanded;
  final bool Function(Map<String, dynamic>)? needsAction;
  final String storageKey;
  final Widget Function(int) recordBuilder;
  const _WeeklyCard({
    super.key,
    required this.group,
    required this.rows,
    required this.initiallyExpanded,
    required this.needsAction,
    required this.storageKey,
    required this.recordBuilder,
  });
  @override
  State<_WeeklyCard> createState() => _WeeklyCardState();
}

class _WeeklyCardState extends State<_WeeklyCard> {
  late bool expanded;
  bool get actionable =>
      widget.needsAction != null &&
      widget.group.indices.any(
        (index) => widget.needsAction!(widget.rows[index]),
      );

  @override
  void initState() {
    super.initState();
    expanded = widget.initiallyExpanded || actionable;
  }

  @override
  void didUpdateWidget(covariant _WeeklyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A refresh can introduce an actionable record into an older week.
    if (actionable) expanded = true;
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.group.start;
    final title = start == null
        ? 'سجلات بلا تاريخ'
        : start == AdminWeek.current()
        ? 'الأسبوع الحالي'
        : 'أسبوع ${AdminWeek.date(start)}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            leading: const Icon(
              Icons.date_range_outlined,
              color: AdminPalette.forest,
            ),
            title: Text(
              '$title · ${widget.group.indices.length} سجل',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              start == null
                  ? 'التاريخ غير متوفر'
                  : '${AdminWeek.range(start)}\nتوقيت سوريا${actionable ? ' · يحتاج متابعة' : ''}',
            ),
            trailing: Icon(expanded ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => expanded = !expanded),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final index in widget.group.indices)
                    widget.recordBuilder(index),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
