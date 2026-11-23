import 'package:flutter/material.dart';

import '../core/utils/admin_utils.dart';
import 'admin_widgets.dart';

String catalogSearchText(String value) => value
    .toLowerCase()
    .trim()
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
      const arabic = '٠١٢٣٤٥٦٧٨٩', persian = '۰۱۲۳۴۵۶۷۸۹';
      return (arabic.contains(match[0]!)
              ? arabic.indexOf(match[0]!)
              : persian.indexOf(match[0]!))
          .toString();
    });

/// Filters the currently returned catalog without extra per-keystroke requests.
class AdminCatalogBrowser extends StatefulWidget {
  const AdminCatalogBrowser({
    super.key,
    required this.rows,
    required this.searchText,
    required this.itemBuilder,
    required this.onRefresh,
    required this.emptyMessage,
    this.actions = const [],
    this.categoryOf,
    this.categoryNames = const [],
    this.statusLabels = const {
      'active': 'فعّالة',
      'draft': 'مسودة',
      'paused': 'متوقفة',
      'archived': 'مؤرشفة',
    },
  });
  final List<Map<String, dynamic>> rows;
  final String Function(Map<String, dynamic>) searchText;
  final String Function(Map<String, dynamic>)? categoryOf;
  final List<String> categoryNames;
  final Widget Function(Map<String, dynamic>) itemBuilder;
  final Future<void> Function() onRefresh;
  final List<Widget> actions;
  final String emptyMessage;
  final Map<String, String> statusLabels;
  @override
  State<AdminCatalogBrowser> createState() => _AdminCatalogBrowserState();
}

class _AdminCatalogBrowserState extends State<AdminCatalogBrowser> {
  final search = TextEditingController();
  String status = '', category = '';
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void clear() => setState(() {
    search.clear();
    status = '';
    category = '';
  });
  @override
  Widget build(BuildContext context) {
    final categories = <String>{
      ...widget.categoryNames.where((name) => name.trim().isNotEmpty),
      if (widget.categoryOf != null)
        ...widget.rows.map(widget.categoryOf!).where((name) => name.isNotEmpty),
    }.toList()..sort();
    if (category.isNotEmpty && !categories.contains(category)) category = '';
    final query = catalogSearchText(search.text);
    final visible = widget.rows
        .where(
          (row) =>
              (query.isEmpty ||
                  catalogSearchText(widget.searchText(row)).contains(query)) &&
              (status.isEmpty || s(row['status']) == status) &&
              (category.isEmpty || widget.categoryOf?.call(row) == category),
        )
        .toList();
    final filters =
        search.text.isNotEmpty || status.isNotEmpty || category.isNotEmpty;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          ...widget.actions,
          if (widget.actions.isNotEmpty) const SizedBox(height: 10),
          TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث عن منتج بالاسم أو الرمز',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح البحث',
                      onPressed: () => setState(search.clear),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          if (widget.statusLabels.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in {
                    '': 'الكل',
                    ...widget.statusLabels,
                  }.entries)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(
                        label: Text(entry.value),
                        selected: status == entry.key,
                        onSelected: (_) => setState(() => status = entry.key),
                      ),
                    ),
                ],
              ),
            ),
          if (categories.isNotEmpty) const SizedBox(height: 12),
          if (categories.isNotEmpty)
            DropdownButtonFormField<String>(
              key: ValueKey(category),
              isExpanded: true,
              initialValue: category,
              decoration: const InputDecoration(labelText: 'التصنيف'),
              items: [
                const DropdownMenuItem(value: '', child: Text('كل التصنيفات')),
                for (final item in categories)
                  DropdownMenuItem(value: item, child: Text(item)),
              ],
              onChanged: (value) => setState(() => category = value ?? ''),
            ),
          if (filters)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: clear,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('مسح البحث والفلاتر'),
              ),
            ),
          const SizedBox(height: 8),
          if (visible.isEmpty)
            EmptyState(
              category.isNotEmpty && query.isEmpty && status.isEmpty
                  ? 'لا توجد منتجات في هذا التصنيف بعد.'
                  : widget.rows.isEmpty
                      ? widget.emptyMessage
                      : 'لا توجد منتجات مطابقة للبحث والتصفية.',
            ),

      ],
    );
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: visible.length + 1,
        itemBuilder: (context, index) => index == 0
            ? header
            : widget.itemBuilder(visible[index - 1]),
      ),
    );
  }
}
