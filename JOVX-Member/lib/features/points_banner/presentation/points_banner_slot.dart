import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_get_card_strings.dart';
import '../../../core/localization/jovx_points_banner_strings.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../get_card/data/spring_card_contact_repository.dart';
import '../../get_card/domain/get_card_contact.dart';
import '../../get_card/presentation/get_card_sheet.dart';
import '../data/api_points_banner_repository.dart';
import '../domain/points_banner.dart';
import 'points_banner_controller.dart';

/// The banner place of a points page. Loads the banner when the page opens and
/// paints nothing (not even spacing) until there is one. A family member gets
/// the «احصل على البطاقة» button under it.
class PointsBannerSlot extends StatefulWidget {
  const PointsBannerSlot({
    super.key,
    required this.familyMember,
    this.refreshes = 0,
    this.repository,
    this.cardContact,
    this.openWhatsApp,
  });

  final bool familyMember;

  /// How often the page was refreshed: a new number asks for the banner again,
  /// so one that administration changed or hid does not stay.
  final int refreshes;
  final PointsBannerRepository? repository;
  final CardContactRepository? cardContact;
  final OpenWhatsApp? openWhatsApp;

  static const bannerKey = Key('points-banner');
  static const buttonKey = Key('points-banner-get-card');

  @override
  State<PointsBannerSlot> createState() => _PointsBannerSlotState();
}

class _PointsBannerSlotState extends State<PointsBannerSlot> {
  late final PointsBannerController _controller = PointsBannerController(
    widget.repository ?? const ApiPointsBannerRepository(),
  );

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void didUpdateWidget(PointsBannerSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshes != oldWidget.refreshes) _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _getCard() async {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final direction = Directionality.maybeOf(context);
    final opened = await openGetCardWhatsApp(
      family: true,
      repository: widget.cardContact ?? SpringCardContactRepository(),
      openWhatsApp: widget.openWhatsApp,
    );
    if (!opened && overlay != null && overlay.mounted) {
      showJovxMessage(
        overlay,
        JovxPointsBannerStrings.unavailable,
        textDirection: direction,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final banner = _controller.banner;
        if (banner == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(
            top: JovxSpacing.sm,
            bottom: JovxSpacing.xs,
          ),
          child: _BannerCard(
            banner: banner,
            onGetCard: widget.familyMember ? _getCard : null,
          ),
        );
      },
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner, required this.onGetCard});

  final PointsBanner banner;
  final VoidCallback? onGetCard;

  @override
  Widget build(BuildContext context) {
    final image = banner.imageUrl;
    final title = banner.title;
    final text = banner.text;
    return Container(
      key: PointsBannerSlot.bannerKey,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.mint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (image != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: JovxCachedNetworkImage(
                url: image,
                optimizeSupabase: false,
                placeholderBuilder: () => const SizedBox.shrink(),
                errorBuilder: () => const SizedBox.shrink(),
              ),
            ),
          if (title != null || text != null || onGetCard != null)
            Padding(
              padding: const EdgeInsets.all(JovxSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  if (title != null && text != null) const SizedBox(height: 4),
                  if (text != null)
                    Text(
                      text,
                      style: const TextStyle(fontSize: 14, height: 1.5),
                    ),
                  if (onGetCard != null) ...[
                    const SizedBox(height: JovxSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: PointsBannerSlot.buttonKey,
                        onPressed: onGetCard,
                        child: const Text(JovxGetCardStrings.button),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
