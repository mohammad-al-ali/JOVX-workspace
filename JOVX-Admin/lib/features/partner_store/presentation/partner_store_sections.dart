import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_form_section.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_store.dart';
import 'partner_store_strings.dart';

/// The week as people here read it: Saturday first.
const storeWeekOrder = [6, 7, 1, 2, 3, 4, 5];

/// The store at a glance: its name, what it is, where it is, and its state.
class StoreHeader extends StatelessWidget {
  const StoreHeader({super.key, required this.store});

  final ManagedStore store;

  @override
  Widget build(BuildContext context) {
    final place = [store.cityName, store.addressName].where((p) => p.isNotEmpty).join('، ');
    final line = [store.categoryName, place].where((p) => p.isNotEmpty).join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AdminSpace.md),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AdminPalette.greenSoft, shape: BoxShape.circle),
              child: const Icon(Icons.store_mall_directory_outlined, color: AdminPalette.forest, size: 28),
            ),
            const SizedBox(width: AdminSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(store.name, style: Theme.of(context).textTheme.titleLarge),
                  if (line.isNotEmpty) Text(line, style: const TextStyle(color: AdminPalette.muted)),
                  const SizedBox(height: AdminSpace.xs),
                  if (store.status.isNotEmpty)
                    AdminStatusChip(
                      store.status.toLowerCase(),
                      label: PartnerStoreStrings.status(store.status),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Why members do not see this store, when they do not.
class StoreStateBanner extends StatelessWidget {
  const StoreStateBanner({super.key, required this.store});

  final ManagedStore store;

  @override
  Widget build(BuildContext context) {
    final note = switch (store.status) {
      'SUSPENDED' => PartnerStoreStrings.suspendedNote,
      'PENDING' => PartnerStoreStrings.pendingNote,
      _ => '',
    };
    if (note.isEmpty) return const SizedBox.shrink();
    return Container(
      key: const Key('store-state-banner'),
      margin: const EdgeInsets.only(top: AdminSpace.sm),
      padding: const EdgeInsets.all(AdminSpace.md),
      decoration: BoxDecoration(
        color: AdminPalette.warning.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(AdminRadius.medium),
        border: Border.all(color: AdminPalette.warning.withValues(alpha: .25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AdminPalette.warning, size: 20),
          const SizedBox(width: AdminSpace.xs),
          Expanded(
            child: Text(
              note,
              style: const TextStyle(color: AdminPalette.warning, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// What members read about the store, with the way to change it.
class StoreDetailsSection extends StatelessWidget {
  const StoreDetailsSection({super.key, required this.store, required this.onEdit});

  final ManagedStore store;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    String shown(String value) => value.isEmpty ? PartnerStoreStrings.none : value;
    final links = [
      if (store.instagramUrl.isNotEmpty) PartnerStoreStrings.instagram,
      if (store.facebookUrl.isNotEmpty) PartnerStoreStrings.facebook,
      if (store.websiteUrl.isNotEmpty) PartnerStoreStrings.website,
    ].join('، ');
    return AdminFormSection(
      icon: Icons.badge_outlined,
      title: PartnerStoreStrings.detailsSection,
      children: [
        AdminFactRow(PartnerStoreStrings.name, shown(store.name)),
        AdminFactRow(PartnerStoreStrings.category, shown(store.categoryName)),
        AdminFactRow(PartnerStoreStrings.city, shown(store.cityName)),
        AdminFactRow(PartnerStoreStrings.area, shown(store.addressName)),
        if (store.addressDetails.isNotEmpty)
          AdminFactRow(PartnerStoreStrings.addressDetails, store.addressDetails),
        AdminFactRow(
          PartnerStoreStrings.phone,
          shown(store.contactPhone),
          key: const Key('store-phone'),
          ltr: store.contactPhone.isNotEmpty,
        ),
        if (store.description.isNotEmpty)
          AdminFactRow(PartnerStoreStrings.description, store.description),
        AdminFactRow(PartnerStoreStrings.links, shown(links)),
        AdminLinkRow(
          key: const Key('store-edit'),
          icon: Icons.edit_outlined,
          label: PartnerStoreStrings.edit,
          onTap: onEdit,
        ),
      ],
    );
  }
}

/// The week's opening hours, Saturday first, with the way to change them.
class StoreHoursSection extends StatelessWidget {
  const StoreHoursSection({super.key, required this.hours, required this.onEdit});

  final List<StoreDay> hours;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final byDay = {for (final day in hours) day.weekday: day};
    return AdminFormSection(
      icon: Icons.schedule_outlined,
      title: PartnerStoreStrings.hoursSection,
      children: [
        if (hours.isEmpty)
          const Text(PartnerStoreStrings.noHours, style: TextStyle(color: AdminPalette.muted))
        else
          for (final weekday in storeWeekOrder)
            if (byDay[weekday] case final day?)
              AdminFactRow(
                PartnerStoreStrings.weekday(weekday),
                day.closed
                    ? PartnerStoreStrings.closed
                    : PartnerStoreStrings.range(day.opensAt ?? '', day.closesAt ?? ''),
                key: Key('store-day-$weekday'),
                ltr: !day.closed,
              ),
        AdminLinkRow(
          key: const Key('store-edit-hours'),
          icon: Icons.edit_calendar_outlined,
          label: PartnerStoreStrings.editHours,
          onTap: onEdit,
        ),
      ],
    );
  }
}
