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
    final number = Text(
      JovxMemberPresentation.memberNumber(memberNumber),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: JovxColors.mintSoft, fontSize: 13, fontWeight: FontWeight.w700),
    );
    return JovxBrandTopPanel(
      key: const Key('family-head'),
      compact: true,
      bar: bar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          // At the two ends of one line; the number goes under when they do not fit.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(
                isHolder ? JovxFamilyStrings.walletTitleHolder : JovxFamilyStrings.holderIs(holderName),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.credit_card_rounded, color: JovxColors.mintSoft, size: 17),
                  const SizedBox(width: 5),
                  Flexible(child: number),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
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
        ],
      ),
    );
  }
}

/// One number of the wallet on a short tile: the icon beside its label and value.
class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(JovxRadii.md),
      ),
      child: Row(
        children: [
          Icon(icon, color: JovxColors.mintSoft, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: JovxColors.mintSoft, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A free seat of the plan, in the list after the members: a tap opens the
/// add form. [onTap] is null while another change is being sent.
class FamilyFreeSeatCard extends StatelessWidget {
  const FamilyFreeSeatCard({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: Material(
          color: JovxColors.emerald.withValues(alpha: .06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(JovxRadii.lg),
            side: BorderSide(color: JovxColors.emerald.withValues(alpha: .45)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: JovxColors.evergreen,
                    child: Icon(Icons.person_add_alt_1, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          JovxFamilyStrings.add,
                          style: TextStyle(color: scheme.primary, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          JovxFamilyStrings.freeSeat,
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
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
