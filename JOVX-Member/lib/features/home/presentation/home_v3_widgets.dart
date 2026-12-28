import '../../../core/localization/jovx_partners_page_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_brand_panel.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/localization/jovx_l10n.dart';

class HomeV3ValueHero extends StatelessWidget {
  final int totalSavings;
  final int monthSavings;
  final int pointsBalance;
  final int daysRemaining;
  final bool hasActivity;
  final bool loading;
  final bool unavailable;
  final bool stale;
  final VoidCallback? onSavingsTap;
  final VoidCallback? onPointsTap;
  final VoidCallback? onMembershipTap;

  const HomeV3ValueHero({
    super.key,
    required this.totalSavings,
    required this.monthSavings,
    required this.pointsBalance,
    required this.daysRemaining,
    required this.hasActivity,
    required this.loading,
    required this.unavailable,
    required this.stale,
    this.onSavingsTap,
    this.onPointsTap,
    this.onMembershipTap,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 360;
    final safeDays = daysRemaining < 0 ? 0 : daysRemaining;
    final value = loading || unavailable
        ? '—'
        : jovxL10n.commonAmountSyp(JovxCurrency.formatSyp(totalSavings));
    final status = loading
        ? jovxL10n.homeSavingsUpdating
        : unavailable
        ? jovxL10n.homeSavingsUpdateFailed
        : stale
        ? jovxL10n.homeSavingsLastAvailable
        : !hasActivity
        ? jovxL10n.homeSavingsStartsWithPurchase
        : null;

    return JovxBrandPanel(
      padding: EdgeInsets.all(compact ? 18 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  jovxL10n.homeFamilySavedQuestion,
                  style: JovxTypography.title.copyWith(
                    color: const Color(0xFFE8C66B),
                    fontSize: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            button: onSavingsTap != null,
            label: jovxL10n.homeViewSavingsDetails,
            child: InkWell(
              onTap: onSavingsTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFFFFEDB3), Color(0xFFE8C66B)],
                      ).createShader(bounds),
                      child: Text(
                        value,
                        textDirection: TextDirection.ltr,
                        style: JovxTypography.numericDisplay.copyWith(
                          color: Colors.white,
                          fontSize: compact ? 40 : 48,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            status ??
                (monthSavings > 0
                    ? jovxL10n.homeSavedThisMonth(JovxCurrency.formatSyp(monthSavings))
                    : jovxL10n.homeEveryUseCounts),
            style: JovxTypography.caption.copyWith(
              color: const Color(0xFFE6ECE8),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(height: 1, color: Color(0x33E8C66B)),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final points = _MembershipMetric(
                label: jovxL10n.commonPoints,
                value: JovxCurrency.formatNumber(
                  pointsBalance < 0 ? 0 : pointsBalance,
                ),
                unit: jovxL10n.commonPointUnit,
                icon: Icons.stars_rounded,
                onTap: onPointsTap,
              );
              final membership = _MembershipMetric(
                label: jovxL10n.homeMembershipDays,
                value: safeDays > 0 ? '$safeDays' : jovxL10n.homeNotActivated,
                unit: safeDays > 0 ? jovxL10n.commonDayLeft : '',
                small: true,
                icon: Icons.calendar_month_rounded,
                onTap: onMembershipTap,
              );
              if (MediaQuery.textScalerOf(context).scale(14) > 21) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    points,
                    const Divider(
                      height: 17,
                      thickness: 1,
                      color: Color(0x33FFFFFF),
                      indent: 12,
                      endIndent: 12,
                    ),
                    membership,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: points),
                    const VerticalDivider(
                      width: 17,
                      thickness: 1,
                      color: Color(0x33FFFFFF),
                      indent: 12,
                      endIndent: 12,
                    ),
                    Expanded(flex: 2, child: membership),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MembershipMetric extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final VoidCallback? onTap;
  final bool small;
  const _MembershipMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    const foreground = Color(0xFFE6ECE8);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0x18000000),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x15FFFFFF)),
          ),
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(36),
                child: Row(
                  children: [
                    Icon(icon, color: foreground, size: small ? 17 : 22),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: JovxTypography.label.copyWith(
                          color: foreground,
                          fontSize: small ? 11 : 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(40),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: JovxTypography.metric.copyWith(
                        color: foreground,
                        fontSize: small ? 20 : 30,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                unit.isEmpty ? ' ' : unit,
                style: JovxTypography.caption.copyWith(
                  color: foreground,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeV3SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  const HomeV3SectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 2, end: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: JovxColors.evergreen, size: 21),
                const SizedBox(width: 7),
              ],
              // With a trailing link the title takes all the remaining width,
              // so it is not wrapped to leave room for empty space.
              Flexible(
                fit: trailing == null ? FlexFit.loose : FlexFit.tight,
                child: Text(
                  title,
                  style: JovxTypography.h3.copyWith(fontSize: 19),
                ),
              ),
              ?trailing,
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 1),
            Text(subtitle!, style: JovxTypography.caption),
          ],
        ],
      ),
    );
  }
}

/// The «عرض الكل» link at the end of every section title of Home.
class HomeSeeAllLink extends StatelessWidget {
  final VoidCallback? onPressed;

  const HomeSeeAllLink({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: JovxColors.brandForest,
      visualDensity: VisualDensity.compact,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(JovxNearbyPartnersStrings.seeAll),
        Icon(Icons.chevron_right, size: 18),
      ],
    ),
  );
}

class HomeV3OrderStrip extends StatelessWidget {
  final String status;
  final String partner;
  final VoidCallback onTap;

  const HomeV3OrderStrip({
    super.key,
    required this.status,
    required this.partner,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: JovxColors.white,
    borderRadius: BorderRadius.circular(JovxRadii.md),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          border: Border.all(color: JovxColors.lightGray),
          borderRadius: BorderRadius.circular(JovxRadii.md),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: JovxColors.mintSoft,
              child: Icon(
                Icons.inventory_2_outlined,
                color: JovxColors.evergreen,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jovxL10n.homeOrderStatus(status),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.label.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    jovxL10n.homeOrderFrom(partner),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              jovxL10n.homeTrackOrder,
              style: JovxTypography.label.copyWith(
                color: JovxColors.evergreen,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: JovxColors.evergreen),
          ],
        ),
      ),
    ),
  );
}

/// Home's "nearby partners": one small card. A tap finds the member and
/// opens the partners page sorted by nearest; no partner cards here.
class HomeV3DiscoveryStrip extends StatelessWidget {
  final bool locating;
  final VoidCallback onShowNearest;
  final VoidCallback onSeeAll;

  const HomeV3DiscoveryStrip({
    super.key,
    required this.locating,
    required this.onShowNearest,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeV3SectionTitle(
          title: JovxNearbyPartnersStrings.title,
          icon: Icons.location_on_outlined,
          trailing: HomeSeeAllLink(
            key: const Key('home-nearby-see-all'),
            onPressed: locating ? null : onSeeAll,
          ),
        ),
        const SizedBox(height: 9),
        _NearbyLocationPrompt(locating: locating, onTap: onShowNearest),
      ],
    );
  }
}

class _NearbyLocationPrompt extends StatelessWidget {
  final bool locating;
  final VoidCallback onTap;

  const _NearbyLocationPrompt({required this.locating, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: JovxColors.white,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      child: InkWell(
        key: const Key('home-nearby-card'),
        onTap: locating ? null : onTap,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(JovxRadii.md),
            border: Border.all(color: JovxColors.lightGray),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: JovxColors.mintSoft,
                  borderRadius: BorderRadius.circular(JovxRadii.sm),
                ),
                child: locating
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.near_me_outlined,
                        color: JovxColors.evergreen,
                        size: 19,
                      ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      locating
                          ? JovxNearbyPartnersStrings.locating
                          : JovxNearbyPartnersStrings.prompt,
                      style: JovxTypography.label.copyWith(
                        color: JovxColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      JovxNearbyPartnersStrings.hint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: JovxTypography.caption,
                    ),
                  ],
                ),
              ),
              if (!locating)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: JovxColors.mintSoft,
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                  ),
                  child: Text(
                    JovxNearbyPartnersStrings.enable,
                    style: JovxTypography.caption.copyWith(
                      color: JovxColors.evergreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
