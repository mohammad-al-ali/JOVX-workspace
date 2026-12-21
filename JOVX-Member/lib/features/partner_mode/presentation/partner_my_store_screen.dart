import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_store_repository.dart';
import 'partner_home_controller.dart';
import 'partner_store_controller.dart';
import 'partner_store_form_screen.dart';
import 'partner_store_hours_sheet.dart';

String _failureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  PartnerHomeFailure.forbidden => JovxPartnerStoreStrings.errors['FORBIDDEN']!,
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.other => JovxPartnerStoreStrings.loadFailed,
};

/// «متجري»: the store's public details and working hours, each with its own edit.
class PartnerMyStoreScreen extends StatelessWidget {
  const PartnerMyStoreScreen({super.key, required this.controller, this.locate});

  final PartnerStoreController controller;

  /// Reads the phone's position for «استخدم موقعي الحالي»; tests replace it.
  final PartnerLocate? locate;

  Future<void> _edit(BuildContext context, PartnerStore store) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerStoreFormScreen(controller: controller, store: store, locate: locate),
        ),
      ),
    );
    if (saved == true && context.mounted) showJovxSnack(context, JovxPartnerStoreStrings.saved);
  }

  Future<void> _hours(BuildContext context, PartnerStore store) async {
    final saved = await showPartnerStoreHoursSheet(context, controller: controller, store: store);
    if (saved == true && context.mounted) showJovxSnack(context, JovxPartnerStoreStrings.hoursSaved);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: const JovxMemberBar(title: JovxPartnerStoreStrings.title),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final section = controller.stores;
        final stores = section.value;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (stores == null)
                section.failed
                    ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.load)
                    : const JovxSkeletonBar(height: 220, radius: 18)
              else ...[
                if (section.failed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: JovxErrorState(
                      message: _failureText(section.failure!),
                      onRetry: controller.load,
                      layout: JovxErrorLayout.banner,
                    ),
                  ),
                if (stores.isEmpty)
                  const JovxEmptyState(icon: Icons.storefront_outlined, title: JovxPartnerStoreStrings.empty),
                for (final s in stores) ...[
                  _Details(store: s, onEdit: () => _edit(context, s)),
                  const SizedBox(height: 14),
                  _Hours(store: s, onEdit: () => _hours(context, s)),
                  const SizedBox(height: 22),
                ],
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.onEdit, required this.editKey, required this.child, this.trailing});
  final String title;
  final VoidCallback onEdit;
  final Key editKey;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: JovxColors.lightGray),
      boxShadow: JovxShadows.soft,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 18)),
            ),
            if (trailing != null) trailing!,
            TextButton.icon(
              key: editKey,
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text(JovxPartnerStoreStrings.edit),
              style: TextButton.styleFrom(foregroundColor: JovxColors.emerald),
            ),
          ],
        ),
        Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: child),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.ltr = false});
  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 118,
          child: Text(label, style: JovxTypography.body.copyWith(color: JovxColors.gray, fontSize: 13)),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? JovxPartnerStoreStrings.none : value,
            textDirection: ltr && value.isNotEmpty ? TextDirection.ltr : null,
            textAlign: TextAlign.start,
            style: JovxTypography.label.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.store, required this.onEdit});
  final PartnerStore store;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final s = store;
    final where = [s.cityName, s.addressName, s.addressDetails].where((e) => e.isNotEmpty).join('، ');
    return _Card(
      title: s.name.isEmpty ? JovxPartnerStoreStrings.detailsTitle : s.name,
      editKey: ValueKey('store-edit-${s.id}'),
      onEdit: onEdit,
      trailing: JovxStatusPill(
        label: JovxPartnerStoreStrings.statuses[s.status] ?? s.status,
        kind: switch (s.status) {
          'ACTIVE' => JovxStatusKind.success,
          'SUSPENDED' => JovxStatusKind.danger,
          _ => JovxStatusKind.gold,
        },
        fontSize: 11,
      ),
      child: Column(
        children: [
          _Row(JovxPartnerStoreStrings.category, s.categoryName),
          _Row(JovxPartnerStoreStrings.location, where),
          _Row(JovxPartnerStoreStrings.phone, s.contactPhone, ltr: true),
          _Row(
            JovxPartnerStoreStrings.map,
            s.latitude != null && s.longitude != null ? JovxPartnerStoreStrings.mapSet : JovxPartnerStoreStrings.mapUnset,
          ),
          _Row(JovxPartnerStoreStrings.description, s.description),
        ],
      ),
    );
  }
}

class _Hours extends StatelessWidget {
  const _Hours({required this.store, required this.onEdit});
  final PartnerStore store;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => _Card(
    title: JovxPartnerStoreStrings.hoursTitle,
    editKey: ValueKey('store-hours-edit-${store.id}'),
    onEdit: onEdit,
    child: store.hours.isEmpty
        ? Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              JovxPartnerStoreStrings.hoursUnset,
              key: ValueKey('store-hours-unset-${store.id}'),
              style: JovxTypography.body.copyWith(color: JovxColors.gray),
            ),
          )
        : Column(
            children: [
              for (final d in store.hours)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      Expanded(child: Text(JovxPartnerStoreStrings.days[d.weekday] ?? '', style: JovxTypography.label)),
                      Text(
                        d.closed ? JovxPartnerStoreStrings.closed : '${d.opensAt ?? ''} - ${d.closesAt ?? ''}',
                        textDirection: d.closed ? null : TextDirection.ltr,
                        style: JovxTypography.label.copyWith(
                          fontWeight: FontWeight.w700,
                          color: d.closed ? JovxColors.gray : JovxColors.evergreen,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
  );
}
