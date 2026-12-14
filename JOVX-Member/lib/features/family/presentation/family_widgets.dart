import 'package:flutter/material.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../domain/family_repository.dart';

/// The green head of the family page, in the Home card's style like the
/// savings, account and card pages: edge to edge with the page's top [bar]
/// inside it, then the household wallet. [holderName] and [memberNumber] are
/// the card holder's (a family account reads them from its profile).
class FamilyWalletPanel extends StatelessWidget {
  const FamilyWalletPanel({
    super.key,
    required this.bar,
    required this.isHolder,
    required this.wallet,
    required this.holderName,
    required this.memberNumber,
  });

  /// The page's top bar, inside the green like on Home.
  final Widget bar;
  final bool isHolder;
  final FamilyWallet? wallet;
  final String holderName;
  final String memberNumber;

  @override
  Widget build(BuildContext context) {
    final w = wallet;
    final savings = isHolder ? w?.familySavings : w?.personalSavings;
    return JovxBrandTopPanel(
      key: const Key('family-head'),
      bar: bar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)),
                child: const Icon(Icons.family_restroom_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isHolder ? JovxFamilyStrings.walletTitleHolder : JovxFamilyStrings.walletTitleMember,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isHolder ? JovxFamilyStrings.holderSubtitle : JovxFamilyStrings.holderIs(holderName),
                      style: const TextStyle(color: JovxColors.mintSoft, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (isHolder)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: JovxColors.mintSoft, borderRadius: BorderRadius.circular(JovxRadii.pill)),
                  child: const Text(
                    JovxFamilyStrings.holderBadge,
                    style: TextStyle(color: JovxColors.evergreen, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  isHolder ? JovxFamilyStrings.familySavings : JovxFamilyStrings.yourSavings,
                  savings == null ? '—' : JovxFamilyStrings.money(JovxCurrency.formatSyp(savings)),
                  Icons.account_balance_wallet_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  JovxFamilyStrings.familyPoints,
                  w?.points == null ? '—' : JovxCurrency.formatNumber(w!.points!),
                  Icons.stars_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.credit_card_rounded, color: JovxColors.lightGray, size: 18),
              const SizedBox(width: 6),
              Text(
                JovxMemberPresentation.memberNumber(memberNumber),
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: JovxColors.mintSoft, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(17)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: JovxColors.mintSoft, size: 20),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: JovxColors.mintSoft, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// One family account of the holder, with its two actions in plain sight: a
/// new PIN and removal.
class FamilyAccountCard extends StatelessWidget {
  const FamilyAccountCard({super.key, required this.account, required this.onResetPin, required this.onRemove});

  final FamilyAccount account;
  final VoidCallback onResetPin;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final added = account.createdAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: JovxColors.emerald.withValues(alpha: .12),
                  child: const Icon(Icons.person_rounded, color: JovxColors.evergreen),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name.isEmpty ? JovxFamilyStrings.memberDefaultName : account.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        JovxMemberPresentation.phone(account.phone),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                      if (added != null)
                        Text(
                          JovxFamilyStrings.addedOn('${added.day}/${added.month}/${added.year}'),
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('family-reset-${account.id}'),
                    onPressed: onResetPin,
                    icon: const Icon(Icons.lock_reset_outlined, size: 18),
                    label: const Text(JovxFamilyStrings.resetPin),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('family-remove-${account.id}'),
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text(JovxFamilyStrings.remove),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(color: scheme.error.withValues(alpha: .45)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What a family account may do, plus the state of the holder's term.
class FamilyMemberInfo extends StatelessWidget {
  const FamilyMemberInfo({super.key, required this.profile});

  final FamilyProfile profile;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.shield_outlined, color: JovxColors.evergreen),
                SizedBox(width: 9),
                Expanded(child: Text(JovxFamilyStrings.policyTitle, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
              ],
            ),
            const SizedBox(height: 8),
            Text(JovxFamilyStrings.planLine(profile.planName, profile.daysRemaining)),
            if (profile.expired)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(JovxFamilyStrings.expiredNote, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 12),
            const _Line(Icons.discount_outlined, JovxFamilyStrings.policyDiscounts),
            const _Line(Icons.account_balance_wallet_outlined, JovxFamilyStrings.policyWallet),
            const _Line(Icons.stars_rounded, JovxFamilyStrings.policyPoints),
            const _Line(Icons.lock_reset_outlined, JovxFamilyStrings.policyPin),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: JovxColors.emerald),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
