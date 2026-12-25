import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_form_section.dart';
import '../../../widgets/admin_widgets.dart';
import '../../partner_tiers/domain/partner_tiers.dart';
import '../../partner_tiers/presentation/partner_tier_style.dart';
import '../../partners_list/domain/partners_list.dart';
import '../../partners_list/presentation/partners_list_strings.dart';
import '../domain/partner_file.dart';
import 'partner_file_strings.dart';

const _list = PartnersListStrings();

/// Who the partner is, at a glance: name, owner, state and tier.
class PartnerFileHeader extends StatelessWidget {
  const PartnerFileHeader({super.key, required this.file});

  final PartnerFile file;

  @override
  Widget build(BuildContext context) {
    final tier = PartnerTierLevel.parse(file.tier);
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
              child: const Icon(Icons.storefront_outlined, color: AdminPalette.forest, size: 28),
            ),
            const SizedBox(width: AdminSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(file.name, style: Theme.of(context).textTheme.titleLarge),
                  if (file.ownerName.isNotEmpty && file.ownerName != file.name)
                    Text(file.ownerName, style: const TextStyle(color: AdminPalette.muted)),
                  const SizedBox(height: AdminSpace.xs),
                  Wrap(
                    spacing: AdminSpace.xs,
                    runSpacing: AdminSpace.xxs,
                    children: [
                      AdminStatusChip(
                        file.status.wire.toLowerCase(),
                        label: _list.status(file.status),
                      ),
                      if (tier.featured) PartnerTierChip(tier: tier),
                    ],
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

/// The small coloured label of a gold, silver or bronze partner.
class PartnerTierChip extends StatelessWidget {
  const PartnerTierChip({super.key, required this.tier});

  final PartnerTierLevel tier;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: tier.soft,
      borderRadius: BorderRadius.circular(AdminRadius.pill),
    ),
    child: Text(
      tier.label,
      style: TextStyle(color: tier.ink, fontSize: 12, fontWeight: FontWeight.w800),
    ),
  );
}

/// What stands in the way of a working partner, with the one way out of it.
class PartnerStateBanner extends StatelessWidget {
  const PartnerStateBanner({
    super.key,
    required this.file,
    required this.busy,
    required this.onActivate,
    required this.onReactivate,
  });

  final PartnerFile file;
  final bool busy;
  final VoidCallback onActivate;
  final VoidCallback onReactivate;

  @override
  Widget build(BuildContext context) {
    final (String note, Color color, VoidCallback? action, String label) = switch (file.status) {
      PartnerStatus.pending => (
        PartnerFileStrings.pendingNote,
        AdminPalette.warning,
        onActivate,
        PartnerFileStrings.activate,
      ),
      PartnerStatus.suspended => (
        PartnerFileStrings.suspendedNote,
        AdminPalette.warning,
        onReactivate,
        PartnerFileStrings.reactivate,
      ),
      PartnerStatus.terminated => (
        PartnerFileStrings.terminatedNote,
        AdminPalette.danger,
        null,
        '',
      ),
      _ => ('', AdminPalette.muted, null, ''),
    };
    if (note.isEmpty) return const SizedBox.shrink();
    return Container(
      key: const Key('partner-state-banner'),
      margin: const EdgeInsets.only(top: AdminSpace.sm),
      padding: const EdgeInsets.all(AdminSpace.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(AdminRadius.medium),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: color, size: 20),
              const SizedBox(width: AdminSpace.xs),
              Expanded(
                child: Text(note, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          if (file.statusReason.isNotEmpty) ...[
            const SizedBox(height: AdminSpace.xxs),
            Text(PartnerFileStrings.reason(file.statusReason)),
          ],
          if (action != null) ...[
            const SizedBox(height: AdminSpace.sm),
            FilledButton(onPressed: busy ? null : action, child: Text(label)),
          ],
        ],
      ),
    );
  }
}

/// The partner's stores: where each is, its state, whether it is on the map,
/// and the way into its management page.
class PartnerStoresSection extends StatelessWidget {
  const PartnerStoresSection({super.key, required this.stores, required this.onManage});

  final List<PartnerStore> stores;
  final ValueChanged<PartnerStore> onManage;

  @override
  Widget build(BuildContext context) => AdminFormSection(
    icon: Icons.store_mall_directory_outlined,
    title: stores.length > 1 ? PartnerFileStrings.storesSection : PartnerFileStrings.storeSection,
    children: [
      if (stores.isEmpty)
        const Text(PartnerFileStrings.noStores, style: TextStyle(color: AdminPalette.muted)),
      for (final store in stores) ...[
        _StoreRow(store),
        AdminLinkRow(
          key: Key('partner-manage-store-${store.id}'),
          icon: Icons.tune_outlined,
          label: PartnerFileStrings.manageStore,
          note: PartnerFileStrings.manageStoreNote,
          onTap: () => onManage(store),
        ),
      ],
    ],
  );
}

class _StoreRow extends StatelessWidget {
  const _StoreRow(this.store);

  final PartnerStore store;

  @override
  Widget build(BuildContext context) {
    final place = [store.city, store.area, store.addressDetails].where((p) => p.isNotEmpty).join('، ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AdminSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(store.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              if (store.status.isNotEmpty)
                AdminStatusChip(
                  store.status.toLowerCase(),
                  label: PartnerFileStrings.storeStatus(store.status),
                ),
            ],
          ),
          if (store.category.isNotEmpty)
            Text(store.category, style: Theme.of(context).textTheme.bodySmall),
          if (place.isNotEmpty) Text(place, style: Theme.of(context).textTheme.bodySmall),
          Row(
            children: [
              Icon(
                store.hasLocation ? Icons.check_circle_outline : Icons.error_outline,
                size: 16,
                color: store.hasLocation ? AdminPalette.success : AdminPalette.warning,
              ),
              const SizedBox(width: AdminSpace.xxs),
              Text(
                store.hasLocation ? PartnerFileStrings.hasLocation : PartnerFileStrings.noLocation,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

