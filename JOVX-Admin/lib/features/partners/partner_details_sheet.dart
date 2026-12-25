import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_widgets.dart';
import '../partner_contact_phone/presentation/partner_contact_phone_strings.dart';
import '../partners_list/domain/partners_list.dart';
import '../partners_list/presentation/partners_list_strings.dart';
import 'partners_screen_strings.dart';

/// What the partners list knows about one partner, one fact in a row.
class PartnerDetailsSheet extends StatelessWidget {
  const PartnerDetailsSheet({
    super.key,
    required this.partner,
    required this.onEditContactPhone,
  });

  final ListedPartner partner;
  final VoidCallback onEditContactPhone;

  static const _list = PartnersListStrings();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AdminSpace.lg,
        0,
        AdminSpace.lg,
        AdminSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  partner.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(width: AdminSpace.xs),
              AdminStatusChip(
                partner.status.wire.toLowerCase(),
                label: _list.status(partner.status),
              ),
            ],
          ),
          const SizedBox(height: AdminSpace.sm),
          if (partner.ownerName.isNotEmpty)
            _Fact(PartnersScreenStrings.owner, partner.ownerName),
          if (partner.phone.isNotEmpty)
            _Fact(PartnersScreenStrings.phone, partner.phone, ltr: true),
          if (partner.discountPercent != null)
            _Fact(PartnersScreenStrings.discount, '${partner.discountPercent}%'),
          _Fact(PartnersScreenStrings.stores, '${partner.storeCount}'),
          const SizedBox(height: AdminSpace.xs),
          Text(
            PartnerContactPhoneStrings.summary(partner.contactPhone),
            key: ValueKey('partner-contact-phone-${partner.id}'),
          ),
          const SizedBox(height: AdminSpace.xxs),
          Text(_list.tierHint, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AdminSpace.md),
          OutlinedButton.icon(
            onPressed: onEditContactPhone,
            icon: const Icon(Icons.chat_outlined),
            label: const Text(PartnerContactPhoneStrings.entry),
          ),
        ],
      ),
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.ltr = false});

  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AdminSpace.xxs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AdminPalette.muted)),
        const SizedBox(width: AdminSpace.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            textDirection: ltr ? TextDirection.ltr : null,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
