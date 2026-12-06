import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../partner_ratings/presentation/partner_ratings_moderation_screen.dart';
import '../../partner_ratings/presentation/partner_ratings_strings.dart';
import '../../store_locations/presentation/store_locations_screen.dart';
import '../../store_locations/presentation/store_locations_strings.dart';
import '../domain/partner_tiers.dart';
import 'partner_tier_style.dart';

/// One partner's tier: pick the tier and, for gold, silver or bronze, the
/// last day it lasts. Pops `true` once the server saved it.
class PartnerTierEditorScreen extends StatefulWidget {
  final TierPartner partner;
  final PartnerTierRepository repository;
  final DateTime today;
  const PartnerTierEditorScreen({
    super.key,
    required this.partner,
    required this.repository,
    required this.today,
  });

  @override
  State<PartnerTierEditorScreen> createState() =>
      _PartnerTierEditorScreenState();
}

class _PartnerTierEditorScreenState extends State<PartnerTierEditorScreen> {
  late PartnerTierLevel tier = widget.partner.tier;
  late DateTime? expiresOn = widget.partner.expiresOn;
  bool saving = false;
  String error = '';

  DateTime get today => tierDay(widget.today);

  /// The server accepts up to five years ahead; the picker offers the same.
  DateTime get lastDay => DateTime(today.year + 5, today.month, today.day);

  static const _shortcuts = {1: 'شهر', 3: '3 أشهر', 6: '6 أشهر', 12: 'سنة'};

  DateTime _plusMonths(int months) {
    final target = DateTime(today.year, today.month + months);
    final lastOfMonth = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      today.day > lastOfMonth ? lastOfMonth : today.day,
    );
  }

  Future<void> _pickDate() async {
    final initial = expiresOn != null && !expiresOn!.isBefore(today)
        ? expiresOn!
        : _plusMonths(1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(lastDay) ? lastDay : initial,
      firstDate: today,
      lastDate: lastDay,
      helpText: 'آخر يوم للرتبة',
    );
    if (picked != null && mounted) {
      setState(() {
        expiresOn = tierDay(picked);
        error = '';
      });
    }
  }

  Future<void> _save() async {
    if (saving) return;
    if (tier.featured && expiresOn == null) {
      setState(() => error = 'اختر آخر يوم للرتبة.');
      return;
    }
    setState(() {
      saving = true;
      error = '';
    });
    try {
      await widget.repository.setTier(
        widget.partner.id,
        tier,
        expiresOn: tier.featured ? expiresOn : null,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on TierChangeException catch (e) {
      if (mounted) setState(() => error = _failureText(e.reason));
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر حفظ الرتبة.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  static String _failureText(TierChangeFailure reason) => switch (reason) {
    TierChangeFailure.invalidExpiry =>
      'التاريخ غير مقبول: من اليوم حتى خمس سنوات.',
    TierChangeFailure.partnerNotFound => 'لم يعد هذا الشريك موجودًا.',
    TierChangeFailure.partnerTerminated => 'شراكة هذا الشريك منتهية.',
    TierChangeFailure.forbidden => 'هذا الحساب لا يملك صلاحية إدارة الرتب.',
    TierChangeFailure.network => 'تعذر الاتصال بالشبكة.',
    TierChangeFailure.unknown => 'تعذر حفظ الرتبة.',
  };

  @override
  Widget build(BuildContext context) {
    final current = widget.partner;
    return Scaffold(
      appBar: AppBar(
        title: Text('رتبة «${current.name}»'),
        actions: [
          // This partner's stores and their map points.
          IconButton(
            key: const Key('tier-partner-locations'),
            tooltip: StoreLocationsStrings.entry,
            icon: const Icon(Icons.place_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StoreLocationsScreen(
                  partnerId: current.id,
                  partnerName: current.name,
                ),
              ),
            ),
          ),
          // This partner's ratings, to read and moderate (hide or restore).
          IconButton(
            key: const Key('tier-partner-ratings'),
            tooltip: const PartnerRatingsStrings().entryPartnerRatings,
            icon: const Icon(Icons.star_outline_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PartnerRatingsModerationScreen(
                  partnerId: current.id,
                  partnerName: current.name,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            current.tier.featured && current.expiresOn != null
                ? 'الآن: ${current.tier.label} حتى ${tierDateText(current.expiresOn!)}'
                : 'الآن: ${current.tier.label}',
            style: const TextStyle(color: AdminPalette.muted),
          ),
          const SizedBox(height: 16),
          const Text('الرتبة', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in PartnerTierLevel.values)
                ChoiceChip(
                  key: ValueKey('tier-option-${option.wire}'),
                  label: Text(option.label),
                  selected: tier == option,
                  showCheckmark: false,
                  selectedColor: option.soft,
                  side: BorderSide(
                    color: tier == option ? option.ink : AdminPalette.line,
                  ),
                  labelStyle: TextStyle(
                    color: option.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() {
                    tier = option;
                    error = '';
                  }),
                ),
            ],
          ),
          if (tier.featured) ...[
            const SizedBox(height: 22),
            const Text(
              'آخر يوم للرتبة',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('tier-date'),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                expiresOn == null ? 'اختر التاريخ' : tierDateText(expiresOn!),
                textDirection: TextDirection.ltr,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final entry in _shortcuts.entries)
                  ActionChip(
                    key: ValueKey('tier-shortcut-${entry.key}'),
                    label: Text(entry.value),
                    onPressed: () => setState(() {
                      expiresOn = _plusMonths(entry.key);
                      error = '';
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'يعود الشريك عاديًا تلقائيًا بعد نهاية هذا اليوم.',
              style: TextStyle(color: AdminPalette.muted, fontSize: 12),
            ),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'الشريك العادي لا يظهر في «شركاء مميزون».',
                style: TextStyle(color: AdminPalette.muted, fontSize: 12),
              ),
            ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              error,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            key: const Key('tier-save'),
            onPressed: saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            child: saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('حفظ الرتبة'),
          ),
        ],
      ),
    );
  }
}
