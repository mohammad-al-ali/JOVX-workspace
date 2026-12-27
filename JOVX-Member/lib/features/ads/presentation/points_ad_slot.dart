import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_get_card_strings.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../get_card/data/spring_card_contact_repository.dart';
import '../../get_card/domain/get_card_contact.dart';
import '../../get_card/presentation/get_card_sheet.dart';
import '../data/api_sponsored_ads_repository.dart';
import '../domain/sponsored_ads.dart';
import 'sponsored_ad_banner.dart';
import 'sponsored_ad_destination.dart';
import 'sponsored_ads_controller.dart';

/// The ad board of the points page and the points store. Paints nothing (not even spacing)
/// until the place has an ad. A family member also gets the «احصل على البطاقة» button under it.
class PointsAdSlot extends StatefulWidget {
  const PointsAdSlot({
    super.key,
    required this.familyMember,
    this.controller,
    this.refreshes = 0,
    this.repository,
    this.cardContact,
    this.openWhatsApp,
    this.imageBuilder = networkAdImage,
  });

  final bool familyMember;

  /// Opens what an ad points to; without it a tap opens nothing.
  final JovxController? controller;

  /// How often the page was refreshed: a new number asks for the ads again.
  final int refreshes;
  final SponsoredAdsRepository? repository;
  final CardContactRepository? cardContact;
  final OpenWhatsApp? openWhatsApp;
  final AdImageBuilder imageBuilder;

  static const buttonKey = Key('points-ad-get-card');

  @override
  State<PointsAdSlot> createState() => _PointsAdSlotState();
}

class _PointsAdSlotState extends State<PointsAdSlot> {
  late final SponsoredAdsController _ads = SponsoredAdsController(
    AdSlot.pointsTop,
    repository: widget.repository ?? const ApiSponsoredAdsRepository(),
  );

  @override
  void initState() {
    super.initState();
    _ads.load();
  }

  @override
  void didUpdateWidget(PointsAdSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshes != oldWidget.refreshes) _ads.load();
  }

  @override
  void dispose() {
    _ads.dispose();
    super.dispose();
  }

  Future<bool> _open(SponsoredAd ad) {
    final controller = widget.controller;
    return controller == null ? Future.value(false) : openSponsoredAd(context, controller, ad);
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
      showJovxMessage(overlay, JovxGetCardStrings.unavailable, textDirection: direction);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SponsoredAdBanner(
          controller: _ads,
          padding: const EdgeInsets.only(top: JovxSpacing.sm, bottom: JovxSpacing.xs),
          onOpen: _open,
          imageBuilder: widget.imageBuilder,
        ),
        if (widget.familyMember)
          ListenableBuilder(
            listenable: _ads,
            builder: (context, _) => _ads.ads.isEmpty
                ? const SizedBox.shrink()
                : FilledButton(
                    key: PointsAdSlot.buttonKey,
                    onPressed: _getCard,
                    child: const Text(JovxGetCardStrings.button),
                  ),
          ),
      ],
    );
  }
}
