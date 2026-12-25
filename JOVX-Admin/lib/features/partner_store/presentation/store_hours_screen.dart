import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/partner_store.dart';
import 'partner_store_sections.dart';
import 'partner_store_strings.dart';

/// Asks for a time of day; null when the admin backs out.
typedef PickStoreTime = Future<TimeOfDay?> Function(BuildContext context, TimeOfDay initial);

Future<TimeOfDay?> _pickWithClock(BuildContext context, TimeOfDay initial) =>
    showTimePicker(context: context, initialTime: initial);

/// The week's opening hours of one store. The whole week is saved at once,
/// as the server replaces it whole. Pops `true` once saved.
class StoreHoursScreen extends StatefulWidget {
  const StoreHoursScreen({
    super.key,
    required this.initial,
    required this.onSave,
    this.pickTime = _pickWithClock,
  });

  /// The stored week; empty while none was ever set.
  final List<StoreDay> initial;

  /// Saves and answers why it failed, or null.
  final Future<PartnerStoreFailure?> Function(List<StoreDay> week) onSave;
  final PickStoreTime pickTime;

  @override
  State<StoreHoursScreen> createState() => _StoreHoursScreenState();
}

class _StoreHoursScreenState extends State<StoreHoursScreen> {
  // A day never set starts from a usual working day; nothing is stored until «حفظ».
  static const _usualOpens = '09:00';
  static const _usualCloses = '21:00';

  late final Map<int, StoreDay> week = {
    for (final weekday in storeWeekOrder) weekday: StoreDay(weekday, opensAt: _usualOpens, closesAt: _usualCloses),
    for (final day in widget.initial) day.weekday: day,
  };
  bool saving = false;
  String? banner;

  static TimeOfDay _time(String? text, String fallback) {
    final parts = (text ?? fallback).split(':');
    return TimeOfDay(hour: int.tryParse(parts.first) ?? 0, minute: int.tryParse(parts.last) ?? 0);
  }

  static String _text(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  void _setOpen(int weekday, bool open) => setState(() {
    final day = week[weekday]!;
    week[weekday] = open
        ? StoreDay(weekday, opensAt: day.opensAt ?? _usualOpens, closesAt: day.closesAt ?? _usualCloses)
        : StoreDay.closed(weekday);
    banner = null;
  });

  Future<void> _pick(int weekday, {required bool opening}) async {
    final day = week[weekday]!;
    final picked = await widget.pickTime(
      context,
      opening ? _time(day.opensAt, _usualOpens) : _time(day.closesAt, _usualCloses),
    );
    if (picked == null || !mounted) return;
    setState(() {
      week[weekday] = opening
          ? day.withTimes(_text(picked), day.closesAt ?? _usualCloses)
          : day.withTimes(day.opensAt ?? _usualOpens, _text(picked));
      banner = null;
    });
  }

  void _copyFirstToAll() => setState(() {
    final first = week[storeWeekOrder.first]!;
    for (final weekday in storeWeekOrder.skip(1)) {
      week[weekday] = first.closed
          ? StoreDay.closed(weekday)
          : StoreDay(weekday, opensAt: first.opensAt, closesAt: first.closesAt);
    }
    banner = null;
  });

  Future<void> _save() async {
    final days = [for (final weekday in storeWeekOrder) week[weekday]!];
    if (days.any((day) => !day.valid)) {
      setState(() => banner = PartnerStoreStrings.sameTimes);
      return;
    }
    setState(() {
      saving = true;
      banner = null;
    });
    final failure = await widget.onSave(days..sort((a, b) => a.weekday.compareTo(b.weekday)));
    if (!mounted) return;
    if (failure == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      saving = false;
      banner = PartnerStoreStrings.actionFailure(failure);
    });
  }

  Widget _timeButton(int weekday, {required bool opening, required String? value}) => Expanded(
    child: OutlinedButton(
      key: Key('store-hours-${opening ? 'opens' : 'closes'}-$weekday'),
      onPressed: saving ? null : () => _pick(weekday, opening: opening),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            opening ? PartnerStoreStrings.opens : PartnerStoreStrings.closes,
            style: const TextStyle(fontSize: 11, color: AdminPalette.muted),
          ),
          Text(
            value ?? '--:--',
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );

  Widget _dayCard(int weekday) {
    final day = week[weekday]!;
    return Card(
      margin: const EdgeInsets.only(bottom: AdminSpace.xs),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AdminSpace.md, AdminSpace.xs, AdminSpace.md, AdminSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    PartnerStoreStrings.weekday(weekday),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  day.closed ? PartnerStoreStrings.closed : PartnerStoreStrings.open,
                  style: TextStyle(color: day.closed ? AdminPalette.muted : AdminPalette.success),
                ),
                const SizedBox(width: AdminSpace.xs),
                Switch(
                  key: Key('store-hours-open-$weekday'),
                  value: !day.closed,
                  onChanged: saving ? null : (open) => _setOpen(weekday, open),
                ),
              ],
            ),
            if (!day.closed) ...[
              Row(
                children: [
                  _timeButton(weekday, opening: true, value: day.opensAt),
                  const SizedBox(width: AdminSpace.sm),
                  _timeButton(weekday, opening: false, value: day.closesAt),
                ],
              ),
              if (!day.valid)
                const Padding(
                  padding: EdgeInsets.only(top: AdminSpace.xxs),
                  child: Text(
                    PartnerStoreStrings.sameTimes,
                    style: TextStyle(color: AdminPalette.danger, fontSize: 12),
                  ),
                )
              else if (day.pastMidnight)
                const Padding(
                  padding: EdgeInsets.only(top: AdminSpace.xxs),
                  child: Text(
                    PartnerStoreStrings.pastMidnight,
                    style: TextStyle(color: AdminPalette.muted, fontSize: 12),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(title: const Text(PartnerStoreStrings.hoursTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AdminSpace.md),
        children: [
          const Text(PartnerStoreStrings.hoursIntro, style: TextStyle(color: AdminPalette.muted)),
          const SizedBox(height: AdminSpace.sm),
          for (final weekday in storeWeekOrder) _dayCard(weekday),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('store-hours-copy'),
              onPressed: saving ? null : _copyFirstToAll,
              icon: const Icon(Icons.copy_all_outlined),
              label: const Text(PartnerStoreStrings.copyToAll),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AdminSpace.md, AdminSpace.xs, AdminSpace.md, AdminSpace.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (banner != null)
                Padding(
                  key: const Key('store-hours-banner'),
                  padding: const EdgeInsets.only(bottom: AdminSpace.xs),
                  child: Text(banner!, style: const TextStyle(color: AdminPalette.danger)),
                ),
              FilledButton(
                key: const Key('store-hours-save'),
                onPressed: saving ? null : _save,
                child: Text(saving ? PartnerStoreStrings.saving : PartnerStoreStrings.save),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
