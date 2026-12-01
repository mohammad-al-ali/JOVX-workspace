import '../../../core/widgets/jovx_v3_chrome.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_brand_panel.dart';

import '../../../core/network/jovx_image_headers.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partners/domain/partner_experience_utils.dart';
import '../../partners/presentation/partner_cover_template.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/design/jovx_spacing.dart';

class HomeV3Header extends StatelessWidget {
  final Widget notificationBell;
  final String avatarUrl;
  final VoidCallback? onProfileTap;

  /// Light-on-dark colours, for when the header sits inside the green panel.
  final bool onDark;

  const HomeV3Header({
    super.key,
    required this.notificationBell,
    this.avatarUrl = '',
    this.onProfileTap,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFFFF9EE);
    return JovxV3BrandRow(
      wordmarkColor: onDark ? cream : JovxColors.evergreen,
      start: _HeaderAction(
        tooltip: 'الحساب',
        onTap: onProfileTap,
        onDark: onDark,
        child: avatarUrl.isEmpty
            ? const Icon(Icons.person_outline_rounded, size: 23)
            : ClipOval(
                child: JovxCachedNetworkImage(
                  url: avatarUrl,
                  headers: jovxImageHeaders(avatarUrl),
                  width: 40,
                  height: 40,
                  cacheWidth: 120,
                  cacheHeight: 120,
                  optimizeSupabase: false,
                  errorBuilder: () =>
                      const Icon(Icons.person_outline_rounded, size: 23),
                ),
              ),
      ),
      end: SizedBox(
        width: 44,
        height: 44,
        child: onDark
            ? IconButtonTheme(
                data: IconButtonThemeData(
                  style: IconButton.styleFrom(foregroundColor: cream),
                ),
                child: notificationBell,
              )
            : notificationBell,
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final String tooltip;
  final VoidCallback? onTap;
  final Widget child;
  final bool onDark;

  const _HeaderAction({
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onDark ? const Color(0x24FFF9EE) : JovxColors.mintSoft,
        shape: CircleBorder(
          side: BorderSide(
            color: onDark ? const Color(0x40FFF9EE) : JovxColors.lightGray,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: IconTheme(
                data: IconThemeData(
                  color: onDark
                      ? const Color(0xFFFFF9EE)
                      : JovxColors.evergreen,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
        : '${JovxCurrency.formatSyp(totalSavings)} ل.س';
    final status = loading
        ? 'جار تحديث التوفير'
        : unavailable
        ? 'تعذر تحديث التوفير'
        : stale
        ? 'آخر بيانات توفير متاحة'
        : !hasActivity
        ? 'توفيرك يبدأ مع أول عملية شراء'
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
                  'كم وفّرت عائلتك؟',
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
            label: 'عرض تفاصيل التوفير',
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
                    ? 'وفّرت ${JovxCurrency.formatSyp(monthSavings)} ل.س هذا الشهر'
                    : 'كل استفادة من عضويتك تصنع فرقاً'),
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
                label: 'النقاط',
                value: JovxCurrency.formatNumber(
                  pointsBalance < 0 ? 0 : pointsBalance,
                ),
                unit: 'نقطة',
                icon: Icons.stars_rounded,
                onTap: onPointsTap,
              );
              final membership = _MembershipMetric(
                label: 'أيام العضوية',
                value: safeDays > 0 ? '$safeDays' : 'غير مفعلة',
                unit: safeDays > 0 ? 'يوم متبقٍ' : '',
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
                    'طلبك $status',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.label.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'من $partner',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'متابعة الطلب',
              style: JovxTypography.label.copyWith(
                color: JovxColors.evergreen,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: JovxColors.evergreen),
          ],
        ),
      ),
    ),
  );
}

class HomeV3DiscoveryStrip extends StatelessWidget {
  final List<PartnerSummary> partners;
  final bool locationReady;
  final bool loading;
  final bool unavailable;
  final bool locating;
  final double? latitude;
  final double? longitude;
  final ValueChanged<PartnerSummary> onPartnerTap;
  final VoidCallback? onSeeAll;
  final VoidCallback? onEnableLocation;
  final Set<String> favorites;
  final ValueChanged<PartnerSummary>? onFavoriteTap;

  const HomeV3DiscoveryStrip({
    super.key,
    required this.partners,
    required this.locationReady,
    this.loading = false,
    this.unavailable = false,
    required this.locating,
    required this.latitude,
    required this.longitude,
    required this.onPartnerTap,
    this.onSeeAll,
    this.onEnableLocation,
    this.favorites = const <String>{},
    this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeV3SectionTitle(
          title: 'شركاء قريبون',
          icon: Icons.location_on_outlined,
          trailing: TextButton(
            onPressed: onSeeAll,
            child: const Text('عرض الكل'),
          ),
        ),
        const SizedBox(height: 9),
        if (!locationReady)
          _NearbyLocationPrompt(locating: locating, onTap: onEnableLocation)
        else if (loading)
          const Padding(
            padding: EdgeInsets.all(JovxSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (unavailable)
          TextButton(
            onPressed: onSeeAll,
            child: const Text(
              'تعذر تحميل الشركاء. افتح القائمة لإعادة المحاولة.',
            ),
          )
        else if (partners.isEmpty)
          InkWell(
            onTap: onSeeAll,
            child: const Padding(
              padding: EdgeInsets.all(JovxSpacing.md),
              child: Text(
                'لا توجد فروع قريبة محددة حالياً. تصفّح جميع الشركاء.',
              ),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < partners.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _DiscoveryPartnerRow(
                    partner: partners[i],
                    favorite: favorites.contains(partners[i].id),
                    onFavoriteTap: onFavoriteTap == null
                        ? null
                        : () => onFavoriteTap!(partners[i]),
                    distanceKm: partnerDistanceKm(
                      partners[i],
                      latitude: latitude,
                      longitude: longitude,
                    ),
                    onTap: () => onPartnerTap(partners[i]),
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _NearbyLocationPrompt extends StatelessWidget {
  final bool locating;
  final VoidCallback? onTap;

  const _NearbyLocationPrompt({required this.locating, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: locating ? null : onTap,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: JovxColors.mintSoft,
                borderRadius: BorderRadius.circular(JovxRadii.sm),
              ),
              child: Icon(
                locating
                    ? Icons.hourglass_top_rounded
                    : Icons.location_on_outlined,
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
                    locating ? 'نحدد موقعك الآن' : 'فعّل موقعك لعرض الأقرب',
                    style: JovxTypography.label.copyWith(
                      color: JovxColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'نستخدم الموقع فقط لترتيب فروع الشركاء حسب المسافة.',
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
                  'تفعيل',
                  style: JovxTypography.caption.copyWith(
                    color: JovxColors.evergreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscoveryPartnerRow extends StatelessWidget {
  final PartnerSummary partner;
  final bool favorite;
  final VoidCallback? onFavoriteTap;
  final double? distanceKm;
  final VoidCallback onTap;

  const _DiscoveryPartnerRow({
    required this.partner,
    this.favorite = false,
    this.onFavoriteTap,
    required this.distanceKm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final discount = partner.discount > 0
        ? 'خصم ${partner.discount.toStringAsFixed(partner.discount % 1 == 0 ? 0 : 1)}%'
        : 'ميزة JOVX';
    final category = partner.category.trim().isEmpty
        ? 'شريك JOVX'
        : partner.category.trim();
    final distance = distanceKm == null
        ? category
        : '$category · ${partnerDistanceText(distanceKm!)}';

    return Material(
      color: JovxColors.white,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(JovxRadii.md),
            border: Border.all(color: JovxColors.lightGray),
            boxShadow: JovxShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 96,
                    child: partner.imageUrl.isEmpty
                        ? const ColoredBox(
                            color: JovxColors.mintSoft,
                            child: Center(
                              child: Icon(
                                Icons.storefront_outlined,
                                color: JovxColors.evergreen,
                                size: 36,
                              ),
                            ),
                          )
                        : JovxCachedNetworkImage(
                            url: partner.imageUrl,
                            headers: jovxImageHeaders(partner.imageUrl),
                            fit: BoxFit.cover,
                            cacheWidth: 400,
                            networkWidth: 500,
                            placeholderBuilder: () => const ColoredBox(
                              color: JovxColors.mintSoft,
                              child: Center(
                                child: Icon(
                                  Icons.storefront_outlined,
                                  color: JovxColors.evergreen,
                                ),
                              ),
                            ),
                            errorBuilder: () => const ColoredBox(
                              color: JovxColors.mintSoft,
                              child: Center(
                                child: Icon(
                                  Icons.storefront_outlined,
                                  color: JovxColors.evergreen,
                                ),
                              ),
                            ),
                          ),
                  ),
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: favorite
                            ? 'إزالة من المفضلة'
                            : 'إضافة للمفضلة',
                        visualDensity: VisualDensity.compact,
                        onPressed: onFavoriteTap,
                        icon: Icon(
                          favorite ? Icons.favorite : Icons.favorite_border,
                          color: JovxColors.evergreen,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: JovxTypography.label.copyWith(
                        color: JovxColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      distance,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: JovxTypography.caption,
                    ),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: PartnerCoverTemplate.discountBackground(
                          partner.name,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        discount,
                        style: JovxTypography.label.copyWith(
                          color: PartnerCoverTemplate.discountForeground(
                            partner.name,
                          ),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The home recommendation remains useful even when no ad campaign is active.
class HomeV3FeaturedPartner extends StatelessWidget {
  final PartnerSummary? partner;
  final VoidCallback onTap;
  const HomeV3FeaturedPartner({super.key, this.partner, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final value = partner;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JovxRadii.md),
        side: const BorderSide(color: JovxColors.lightGray),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          textDirection: TextDirection.ltr,
          children: [
            SizedBox(
              width: 118,
              height: 104,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (value != null && value.imageUrl.isNotEmpty)
                    JovxCachedNetworkImage(
                      url: value.imageUrl,
                      headers: jovxImageHeaders(value.imageUrl),
                      fit: BoxFit.cover,
                      networkWidth: 400,
                      errorBuilder: () => const ColoredBox(
                        color: JovxColors.mintSoft,
                        child: Icon(
                          Icons.storefront,
                          color: JovxColors.evergreen,
                        ),
                      ),
                    )
                  else
                    const ColoredBox(
                      color: JovxColors.mintSoft,
                      child: Icon(
                        Icons.storefront,
                        color: JovxColors.evergreen,
                        size: 36,
                      ),
                    ),
                  if (value != null && value.discount > 0)
                    Positioned(
                      top: 8,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: PartnerCoverTemplate.discountBackground(
                            value.name,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'خصم ${value.discount.toStringAsFixed(value.discount % 1 == 0 ? 0 : 1)}%',
                          style: TextStyle(
                            color: PartnerCoverTemplate.discountForeground(
                              value.name,
                            ),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(JovxSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value?.name ?? 'اكتشف شركاء JOVX',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: JovxTypography.title.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      value?.category ?? 'تصفّح الشركاء والعروض المتاحة',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: JovxTypography.caption,
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.chevron_left, color: JovxColors.evergreen),
            ),
          ],
        ),
      ),
    );
  }
}
