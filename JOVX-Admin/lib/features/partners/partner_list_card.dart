import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_widgets.dart';
import '../partner_file/presentation/partner_file_sections.dart';
import '../partner_file/presentation/partner_file_strings.dart';
import '../partner_tiers/domain/partner_tiers.dart';
import '../partners_list/domain/partners_list.dart';
import '../partners_list/presentation/partners_list_strings.dart';
import 'partners_screen_strings.dart';

const _list = PartnersListStrings();

/// One partner of the list: who it is, its state, and the way into its file.
/// A partner still waiting offers its activation right on the row.
class PartnerListCard extends StatelessWidget {
  const PartnerListCard({
    super.key,
    required this.partner,
    required this.activating,
    required this.onOpen,
    required this.onActivate,
  });

  final ListedPartner partner;
  final bool activating;
  final VoidCallback onOpen;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final tier = PartnerTierLevel.parse(partner.tier);
    final small = Theme.of(context).textTheme.bodySmall;
    final facts = [
      if (partner.discountPercent != null)
        PartnersScreenStrings.discount(partnerPercentText(partner.discountPercent!)),
      if (partner.storeCount > 1) PartnersScreenStrings.stores(partner.storeCount),
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('partner-row-${partner.id}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(AdminSpace.sm),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AdminPalette.greenSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.storefront_outlined, color: AdminPalette.forest),
              ),
              const SizedBox(width: AdminSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    if (partner.ownerName.isNotEmpty && partner.ownerName != partner.name)
                      Text(partner.ownerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
                    if (partner.phone.isNotEmpty)
                      Text(partner.phone, textDirection: TextDirection.ltr, style: small),
                    const SizedBox(height: AdminSpace.xxs),
                    Wrap(
                      spacing: AdminSpace.xs,
                      runSpacing: AdminSpace.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AdminStatusChip(
                          partner.status.wire.toLowerCase(),
                          label: _list.status(partner.status),
                        ),
                        if (tier.featured) PartnerTierChip(tier: tier),
                        if (facts.isNotEmpty) Text(facts, style: small),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AdminSpace.xs),
              if (partner.status == PartnerStatus.pending)
                FilledButton.tonal(
                  onPressed: activating ? null : onActivate,
                  child: activating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_list.activate),
                )
              else
                const Icon(Icons.chevron_right, color: AdminPalette.muted),
            ],
          ),
        ),
      ),
    );
  }
}
