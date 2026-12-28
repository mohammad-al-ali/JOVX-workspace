import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_store_repository.dart';
import 'partner_store_logo.dart';
import '../../../core/localization/jovx_l10n.dart';

/// The store's settings as separate cards: information, address and contact, map position and
/// working hours. Each card has its own edit button; the first three open the same details form.
class PartnerStoreSections extends StatelessWidget {
  const PartnerStoreSections({
    super.key,
    required this.store,
    required this.onEdit,
    required this.onHours,
    required this.onChangeLogo,
    required this.onRemoveLogo,
  });

  final PartnerStore store;
  final VoidCallback onEdit;
  final VoidCallback onHours;
  final VoidCallback onChangeLogo;
  final VoidCallback onRemoveLogo;

  @override
  Widget build(BuildContext context) {
    final s = store;
    final where = [s.cityName, s.addressName, s.addressDetails].where((e) => e.isNotEmpty).join(jovxL10n.commonListSeparator);
    final located = s.latitude != null && s.longitude != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PartnerStoreLogoCard(store: s, onChange: onChangeLogo, onRemove: onRemoveLogo),
        const SizedBox(height: 12),
        _Card(
          icon: Icons.storefront_outlined,
          title: s.name.isEmpty ? JovxPartnerStoreStrings.sectionBasics : s.name,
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
              _Row(JovxPartnerStoreStrings.description, s.description),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          icon: Icons.place_outlined,
          title: JovxPartnerStoreStrings.sectionContact,
          editKey: ValueKey('store-contact-edit-${s.id}'),
          onEdit: onEdit,
          child: Column(
            children: [
              _Row(JovxPartnerStoreStrings.location, where),
              _Row(JovxPartnerStoreStrings.phone, s.contactPhone, ltr: true),
              _Row(JovxPartnerStoreStrings.instagram, s.instagramUrl, ltr: true),
              _Row(JovxPartnerStoreStrings.facebook, s.facebookUrl, ltr: true),
              _Row(JovxPartnerStoreStrings.website, s.websiteUrl, ltr: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          icon: Icons.map_outlined,
          title: JovxPartnerStoreStrings.sectionMap,
          editKey: ValueKey('store-map-edit-${s.id}'),
          onEdit: onEdit,
          trailing: JovxStatusPill(
            label: located ? JovxPartnerStoreStrings.mapSet : JovxPartnerStoreStrings.mapUnset,
            kind: located ? JovxStatusKind.success : JovxStatusKind.gold,
            fontSize: 11,
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              located ? JovxPartnerStoreStrings.mapHelpSet : JovxPartnerStoreStrings.mapHelpUnset,
              style: JovxTypography.body.copyWith(color: JovxColors.gray),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Hours(store: s, onEdit: onHours),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.icon, required this.title, required this.onEdit, required this.editKey, required this.child, this.trailing});
  final IconData icon;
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
            Icon(icon, color: JovxColors.emerald, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 17),
                  ),
                  if (trailing != null) ...[const SizedBox(height: 6), trailing!],
                ],
              ),
            ),
            TextButton.icon(
              key: editKey,
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(JovxPartnerStoreStrings.edit),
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

class _Hours extends StatelessWidget {
  const _Hours({required this.store, required this.onEdit});
  final PartnerStore store;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => _Card(
    icon: Icons.schedule_rounded,
    title: JovxPartnerStoreStrings.sectionHours,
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
