import 'package:flutter/material.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_radius.dart';
import '../../../../core/localization/jovx_savings_history_strings.dart';
import '../../domain/savings_history.dart';

typedef _S = JovxSavingsHistoryStrings;

/// The search box with the filter button beside it, as on the partners page.
class SavingsSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;
  final VoidCallback onClear;
  final int filterCount;
  final VoidCallback onFilter;

  const SavingsSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.filterCount,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(JovxRadii.md),
      borderSide: const BorderSide(color: JovxColors.lightGray),
    );
    final on = filterCount > 0;
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('savings-search'),
            controller: controller,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted(),
            textInputAction: TextInputAction.search,
            maxLength: SavingsHistoryQuery.maxTextLength,
            decoration: InputDecoration(
              hintText: _S.searchHint,
              counterText: '',
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: _S.clear,
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: JovxColors.white,
              border: border,
              enabledBorder: border,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox.square(
          dimension: 48,
          child: Material(
            color: on ? JovxColors.evergreen : JovxColors.white,
            borderRadius: BorderRadius.circular(JovxRadii.md),
            child: InkWell(
              key: const Key('savings-filter'),
              onTap: onFilter,
              borderRadius: BorderRadius.circular(JovxRadii.md),
              child: Tooltip(
                message: _S.filter,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(JovxRadii.md),
                    border: Border.all(
                      color: on ? JovxColors.evergreen : JovxColors.lightGray,
                    ),
                  ),
                  child: Center(
                    child: Badge(
                      isLabelVisible: on,
                      backgroundColor: JovxColors.warmAccent,
                      textColor: JovxColors.evergreen,
                      label: Text('$filterCount'),
                      child: Icon(
                        Icons.tune_rounded,
                        color: on ? JovxColors.white : JovxColors.evergreen,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The results count, then a removable chip per filter that is on.
class SavingsResultsLine extends StatelessWidget {
  final SavingsHistoryQuery query;
  final int matching;
  final bool loading;
  final ValueChanged<SavingsHistoryQuery> onChanged;

  const SavingsResultsLine({
    super.key,
    required this.query,
    required this.matching,
    required this.loading,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (query.period != SavingsPeriod.all)
        _chip(
          'savings-active-period',
          query.period == SavingsPeriod.custom
              ? _S.customRange(query.from, query.to)
              : _S.periodLabel(query.period),
          () => onChanged(query.copyWith(period: SavingsPeriod.all)),
        ),
      if (query.sort != SavingsSort.newest)
        _chip(
          'savings-active-sort',
          _S.sortLabel(query.sort),
          () => onChanged(query.copyWith(sort: SavingsSort.newest)),
        ),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 4),
          child: Text(
            loading ? ' ' : _S.results(matching),
            key: const Key('savings-results'),
            style: const TextStyle(
              color: JovxColors.gray,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ...chips,
      ],
    );
  }

  Widget _chip(String key, String label, VoidCallback onRemove) => InputChip(
    key: Key(key),
    label: Text(label),
    onDeleted: onRemove,
    deleteButtonTooltipMessage: _S.removeFilter,
    visualDensity: VisualDensity.compact,
    labelStyle: const TextStyle(
      color: JovxColors.evergreen,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
    backgroundColor: JovxColors.mintSoft,
    side: BorderSide.none,
  );
}

/// The filter sheet: period and order. Returns the new query, or null.
Future<SavingsHistoryQuery?> showSavingsFilterSheet(
  BuildContext context,
  SavingsHistoryQuery current, {
  required SavingsDay today,
}) => showModalBottomSheet<SavingsHistoryQuery>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _FilterSheet(current: current, today: today),
);

class _FilterSheet extends StatefulWidget {
  final SavingsHistoryQuery current;
  final SavingsDay today;
  const _FilterSheet({required this.current, required this.today});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late SavingsHistoryQuery draft = widget.current;

  Future<void> _pick({required bool from}) async {
    final today = DateTime(
      widget.today.year,
      widget.today.month,
      widget.today.day,
    );
    final current = from ? draft.from : draft.to;
    final picked = await showDatePicker(
      context: context,
      initialDate: current == null
          ? today
          : DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2024),
      lastDate: today,
      helpText: from ? _S.from : _S.to,
    );
    if (picked == null || !mounted) return;
    final day = (year: picked.year, month: picked.month, day: picked.day);
    setState(() {
      var next = draft.copyWith(
        period: SavingsPeriod.custom,
        from: from ? day : null,
        to: from ? null : day,
      );
      // A start after the end swaps them, so the range always makes sense.
      final a = next.from, b = next.to;
      if (a != null && b != null && _after(a, b)) {
        next = SavingsHistoryQuery(
          text: next.text,
          period: SavingsPeriod.custom,
          from: b,
          to: a,
          sort: next.sort,
        );
      }
      draft = next;
    });
  }

  static bool _after(SavingsDay a, SavingsDay b) => DateTime(
    a.year,
    a.month,
    a.day,
  ).isAfter(DateTime(b.year, b.month, b.day));

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: JovxColors.evergreen,
      fontWeight: FontWeight.w700,
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_S.period, style: title),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final period in SavingsPeriod.values)
                  ChoiceChip(
                    key: Key('savings-period-${period.name}'),
                    label: Text(_S.periodLabel(period)),
                    selected: draft.period == period,
                    showCheckmark: false,
                    onSelected: (_) =>
                        setState(() => draft = draft.copyWith(period: period)),
                  ),
              ],
            ),
            if (draft.period == SavingsPeriod.custom) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('savings-period-from'),
                      onPressed: () => _pick(from: true),
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        draft.from == null
                            ? '${_S.from}: ${_S.pickDay}'
                            : '${_S.from}: ${_S.day(draft.from!)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('savings-period-to'),
                      onPressed: () => _pick(from: false),
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        draft.to == null
                            ? '${_S.to}: ${_S.pickDay}'
                            : '${_S.to}: ${_S.day(draft.to!)}',
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Text(_S.sort, style: title),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sort in SavingsSort.values)
                  ChoiceChip(
                    key: Key('savings-sort-${sort.name}'),
                    label: Text(_S.sortLabel(sort)),
                    selected: draft.sort == sort,
                    showCheckmark: false,
                    onSelected: (_) =>
                        setState(() => draft = draft.copyWith(sort: sort)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                TextButton(
                  key: const Key('savings-filter-clear'),
                  onPressed: () => setState(
                    () => draft = SavingsHistoryQuery(text: draft.text),
                  ),
                  child: const Text(_S.clearAll),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('savings-filter-apply'),
                  onPressed: () => Navigator.pop(context, draft),
                  child: const Text(_S.apply),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
