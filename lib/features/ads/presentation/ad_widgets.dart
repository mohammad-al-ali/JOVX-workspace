import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../catalog/data/catalog_repository.dart';
import '../data/ads_repository.dart';
import '../domain/ad_models.dart';
import '../../../core/design/jovx_spacing.dart';

class JovxAdSlot extends StatefulWidget {
  final AdsRepository repository;
  final String placement;
  final String city;
  final String category;
  final List<PartnerSummary> partners;
  final ValueChanged<PartnerSummary> onPartnerTap;
  final bool compact;

  const JovxAdSlot({
    super.key,
    required this.repository,
    required this.placement,
    required this.partners,
    required this.onPartnerTap,
    this.city = '',
    this.category = '',
    this.compact = false,
  });

  @override
  State<JovxAdSlot> createState() => _JovxAdSlotState();
}

class _JovxAdSlotState extends State<JovxAdSlot> {
  JovxAd? ad;
  bool loaded = false;
  bool impressionSent = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant JovxAdSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placement != widget.placement ||
        oldWidget.city != widget.city ||
        oldWidget.category != widget.category) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    loaded = false;
    impressionSent = false;
    if (mounted) setState(() {});
    try {
      final value = await widget.repository.decide(
        placement: widget.placement,
        city: widget.city,
        category: widget.category,
      );
      if (!mounted) return;
      ad = value;
      loaded = true;
      setState(() {});
      if (value != null && !impressionSent) {
        impressionSent = true;
        unawaited(widget.repository.track(value, 'impression'));
      }
    } catch (_) {
      if (!mounted) return;
      ad = null;
      loaded = true;
      setState(() {});
    }
  }

  Future<void> _tap() async {
    final value = ad;
    if (value == null) return;
    unawaited(widget.repository.track(value, 'click'));

    PartnerSummary? partner;
    if (value.destinationType == 'partner' && value.destinationId.isNotEmpty) {
      for (final p in widget.partners) {
        if (p.id == value.destinationId) {
          partner = p;
          break;
        }
      }
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _OfferDetailsSheet(
        ad: value,
        repository: widget.repository,
        partner: partner,
        onOpenPartner: partner == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                unawaited(widget.repository.track(value, 'partner_view'));
                widget.onPartnerTap(partner!);
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded || ad == null) return const SizedBox.shrink();
    final value = ad!;
    return widget.compact
        ? _CompactAdCard(ad: value, onTap: _tap)
        : _SpotlightAdCard(ad: value, onTap: _tap);
  }
}

class _SpotlightAdCard extends StatelessWidget {
  final JovxAd ad;
  final VoidCallback onTap;
  const _SpotlightAdCard({required this.ad, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasImage = ad.imageUrl.isNotEmpty;
    final cta = ad.ctaLabel.trim().isEmpty ? 'اكتشف العرض' : ad.ctaLabel.trim();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: JovxColors.evergreen,
        borderRadius: BorderRadius.circular(22),
        boxShadow: JovxShadows.softLift,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasImage)
                JovxCachedNetworkImage(
                  url: ad.imageUrl,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerLeft,
                  networkWidth: 900,
                  errorBuilder: () => const ColoredBox(
                    color: JovxColors.evergreen,
                  ),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
                      Color(0xFA00140F),
                      Color(0xE300140F),
                      Color(0x7600140F),
                      Color(0x1800140F),
                    ],
                    stops: [0.0, .38, .72, 1.0],
                  ),
                ),
              ),
              PositionedDirectional(
                top: 12,
                start: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x9900140F),
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                    border: Border.all(color: const Color(0x55FFFFFF)),
                  ),
                  child: const Text(
                    'إعلان',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 12,
                end: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: JovxColors.warmSoft,
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 12,
                        color: JovxColors.evergreen,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'مميز اليوم',
                        style: TextStyle(
                          color: JovxColors.evergreen,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PositionedDirectional(
                top: 43,
                bottom: 11,
                start: 14,
                end: hasImage ? 94 : 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      ad.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.04,
                      ),
                    ),
                    if (ad.offerText.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        ad.offerText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: JovxColors.warmAccent,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(JovxRadii.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          textDirection: TextDirection.rtl,
                          children: [
                            Flexible(
                              child: Text(
                                cta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: JovxColors.evergreen,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_back_rounded,
                              size: 15,
                              color: JovxColors.evergreen,
                            ),
                          ],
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

class _CompactAdCard extends StatelessWidget {
  final JovxAd ad;
  final VoidCallback onTap;
  const _CompactAdCard({required this.ad, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              if (ad.imageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: JovxCachedNetworkImage(
                    url: ad.imageUrl,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    cacheWidth: 144,
                    cacheHeight: 144,
                    networkWidth: 200,
                    errorBuilder: () => const SizedBox(width: 0, height: 72),
                  ),
                ),
              if (ad.imageUrl.isNotEmpty) const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Text('مميز', style: TextStyle(color: JovxColors.emerald, fontSize: 11, fontWeight: FontWeight.w700)),
                      if (ad.offerText.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(child: Text(ad.offerText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: JovxColors.warmAccent, fontWeight: FontWeight.w700))),
                      ],
                    ]),
                    const SizedBox(height: 4),
                    Text(ad.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    if (ad.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(ad.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: JovxColors.gray)),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_left),
            ],
          ),
        ),
      ),
    );
  }
}


class _OfferDetailsSheet extends StatefulWidget {
  final JovxAd ad;
  final AdsRepository repository;
  final PartnerSummary? partner;
  final VoidCallback? onOpenPartner;

  const _OfferDetailsSheet({
    required this.ad,
    required this.repository,
    required this.partner,
    required this.onOpenPartner,
  });

  @override
  State<_OfferDetailsSheet> createState() => _OfferDetailsSheetState();
}

class _OfferDetailsSheetState extends State<_OfferDetailsSheet> {
  bool requesting = false;
  AdOfferRequest? request;
  String error = '';

  Future<void> _requestOffer() async {
    if (requesting) return;
    setState(() {
      requesting = true;
      error = '';
    });
    try {
      final value = await widget.repository.requestOffer(widget.ad);
      if (!mounted) return;
      setState(() {
        request = value;
        requesting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        requesting = false;
        error = 'تعذر طلب العرض الآن. جرّب مرة ثانية.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ad = widget.ad;
    final canRequest = ad.destinationType == 'offer' && ad.destinationId.isNotEmpty;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.58,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            controller: controller,
            padding: EdgeInsets.zero,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 210,
                    width: double.infinity,
                    child: ad.imageUrl.isEmpty
                        ? const ColoredBox(color: JovxColors.evergreen)
                        : JovxCachedNetworkImage(
                            url: ad.imageUrl,
                            fit: BoxFit.cover,
                            networkWidth: 900,
                            errorBuilder: () =>
                                const ColoredBox(color: JovxColors.evergreen),
                          ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x1100140F), Color(0xA600140F)],
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 16,
                    start: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: JovxColors.warmSoft,
                        borderRadius: BorderRadius.circular(JovxRadii.pill),
                      ),
                      child: Text(
                        ad.destinationType == 'offer' ? 'عرض مميز' : 'إعلان مميز',
                        style: const TextStyle(
                          color: JovxColors.evergreen,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 12,
                    end: 12,
                    child: IconButton.filledTonal(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  PositionedDirectional(
                    start: 20,
                    end: 20,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ad.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (widget.partner != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.partner!.name,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (ad.offerText.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(JovxSpacing.md),
                        decoration: BoxDecoration(
                          color: JovxColors.warmSoft,
                          borderRadius: BorderRadius.circular(JovxRadii.lg),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.local_offer_outlined, color: JovxColors.evergreen),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                ad.offerText,
                                style: const TextStyle(
                                  color: JovxColors.evergreen,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (ad.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        ad.destinationType == 'offer' ? 'تفاصيل العرض' : 'التفاصيل',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        ad.subtitle,
                        style: const TextStyle(
                          color: JovxColors.gray,
                          fontSize: 14,
                          height: 1.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (ad.disclaimer.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      const Text(
                        'الشروط',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        ad.disclaimer,
                        style: const TextStyle(
                          color: JovxColors.gray,
                          fontSize: 13,
                          height: 1.55,
                        ),
                      ),
                    ],
                    if (request != null) ...[
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: JovxColors.mintSoft,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: JovxColors.emerald.withValues(alpha: 0.18)),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: JovxColors.emerald, size: 34),
                            const SizedBox(height: 8),
                            const Text(
                              'تم طلب العرض',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'احتفظ برقم الطلب وأبرزه للشريك عند الاستفادة من العرض.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: JovxColors.gray, fontSize: 12, height: 1.5),
                            ),
                            const SizedBox(height: 12),
                            SelectableText(
                              request!.requestCode,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: JovxColors.evergreen,
                                fontSize: 23,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (error.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(error, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                    ],
                    const SizedBox(height: 22),
                    if (canRequest && request == null)
                      FilledButton.icon(
                        onPressed: requesting ? null : _requestOffer,
                        icon: requesting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.confirmation_number_outlined),
                        label: Text(requesting ? 'جاري طلب العرض...' : 'طلب العرض'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          backgroundColor: JovxColors.evergreen,
                          foregroundColor: Colors.white,
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                      ),
                    if (widget.onOpenPartner != null) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: widget.onOpenPartner,
                        icon: const Icon(Icons.storefront_outlined),
                        label: const Text('عرض صفحة الشريك'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          foregroundColor: JovxColors.evergreen,
                          side: const BorderSide(color: JovxColors.emerald),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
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
