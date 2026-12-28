import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../domain/partner_store_repository.dart';
import 'partner_store_controller.dart';

/// Opens the week editor. Completes with true once the server accepted the hours.
Future<bool?> showPartnerStoreHoursSheet(
  BuildContext context, {
  required PartnerStoreController controller,
  required PartnerStore store,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  isDismissible: false,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => Directionality(
    textDirection: jovxTextDirection,
    child: PartnerStoreHoursSheet(controller: controller, store: store),
  ),
);

String _two(int v) => v.toString().padLeft(2, '0');

/// The whole week at once: the server replaces all seven days together.
class PartnerStoreHoursSheet extends StatefulWidget {
  const PartnerStoreHoursSheet({super.key, required this.controller, required this.store});

  final PartnerStoreController controller;
  final PartnerStore store;

  @override
  State<PartnerStoreHoursSheet> createState() => _PartnerStoreHoursSheetState();
}

class _PartnerStoreHoursSheetState extends State<PartnerStoreHoursSheet> {
  late final List<PartnerDayHours> _days = [
    for (var d = 1; d <= 7; d++)
      widget.store.hours.where((h) => h.weekday == d).firstOrNull ??
          PartnerDayHours(weekday: d, closed: false, opensAt: '09:00', closesAt: '21:00'),
  ];
  bool _busy = false;
  String? _error;

  void _set(int index, PartnerDayHours day) => setState(() {
    _days[index] = day;
    _error = null;
  });

  Future<void> _pickTime(int index, {required bool opening}) async {
    final d = _days[index];
    final current = (opening ? d.opensAt : d.closesAt) ?? (opening ? '09:00' : '21:00');
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.tryParse(parts.first) ?? 9, minute: int.tryParse(parts.last) ?? 0),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    final text = '${_two(picked.hour)}:${_two(picked.minute)}';
    _set(
      index,
      PartnerDayHours(
        weekday: d.weekday,
        closed: false,
        opensAt: opening ? text : d.opensAt,
        closesAt: opening ? d.closesAt : text,
      ),
    );
  }

  Future<void> _submit() async {
    // Only what the form itself can see; the server validates the week.
    for (final d in _days) {
      if (!d.closed && d.opensAt == d.closesAt) {
        setState(() => _error = JovxPartnerStoreStrings.sameTimes(JovxPartnerStoreStrings.days[d.weekday]!));
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.saveHours(widget.store.id, List.of(_days));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = partnerStoreErrorText(e);
        });
      }
    }
  }

  Widget _time(int index, {required bool opening}) {
    final d = _days[index];
    return OutlinedButton(
      key: ValueKey('hours-${opening ? 'open' : 'close'}-${d.weekday}'),
      onPressed: _busy ? null : () => _pickTime(index, opening: opening),
      style: OutlinedButton.styleFrom(
        foregroundColor: JovxColors.evergreen,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(64, 38),
      ),
      child: Text((opening ? d.opensAt : d.closesAt) ?? '', textDirection: TextDirection.ltr),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            JovxPartnerStoreStrings.hoursTitle,
            style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 20),
          ),
          const SizedBox(height: 6),
          Text(JovxPartnerStoreStrings.hoursNote, style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
          const SizedBox(height: 8),
          for (final (i, d) in _days.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 74,
                    child: Text(
                      JovxPartnerStoreStrings.days[d.weekday]!,
                      style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch(
                    key: ValueKey('hours-open-switch-${d.weekday}'),
                    value: !d.closed,
                    activeThumbColor: JovxColors.emerald,
                    onChanged: _busy
                        ? null
                        : (open) => _set(
                            i,
                            open
                                ? PartnerDayHours(
                                    weekday: d.weekday,
                                    closed: false,
                                    opensAt: d.opensAt ?? '09:00',
                                    closesAt: d.closesAt ?? '21:00',
                                  )
                                : PartnerDayHours(weekday: d.weekday, closed: true),
                          ),
                  ),
                  const Spacer(),
                  if (d.closed)
                    Text(JovxPartnerStoreStrings.closed, style: JovxTypography.label.copyWith(color: JovxColors.gray))
                  else ...[
                    _time(i, opening: true),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('-')),
                    _time(i, opening: false),
                  ],
                ],
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, key: const Key('hours-error'), style: const TextStyle(color: JovxColors.error)),
            ),
          const SizedBox(height: 14),
          FilledButton(
            key: const Key('hours-save'),
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: JovxColors.evergreen),
            child: Text(_busy ? JovxPartnerStoreStrings.saving : JovxPartnerStoreStrings.saveHours),
          ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(JovxPartnerStoreStrings.cancel),
          ),
        ],
      ),
    ),
  );
}
