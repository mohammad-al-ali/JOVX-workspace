part of 'jovx_partner_card.dart';

/// The card of a gold, silver or bronze partner (owner's design, 2026-12-15):
/// a metal frame round the picture with the tier's name on a tab, a metal
/// panel with the name, the category with the distance, and the rating, and
/// the discount on the seam between them.
///
/// It is as high as the regular card ([JovxPartnerCard.heightFor]) and its
/// name starts at the same height, so the two stand side by side in one grid.
class _TierCard extends StatelessWidget {
  static const _maxOrnamentTextScale = 1.3;

  final JovxPartnerCard card;
  final PartnerTier tier;
  const _TierCard({required this.card, required this.tier});

  String get _tabText => switch (tier) {
    PartnerTier.gold => JovxPartnerTierStrings.goldTab,
    PartnerTier.silver => JovxPartnerTierStrings.silverTab,
    PartnerTier.bronze => JovxPartnerTierStrings.bronzeTab,
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(
        box.maxWidth,
        JovxPartnerCard.heightFor(
          box.maxWidth,
          MediaQuery.textScalerOf(context),
          ratingLine: card.ratingLine,
        ),
      );
      final metal = PartnerTierMetal.of(tier);
      final g = PartnerTierCardGeometry(
        size,
        size.width / JovxMediaPolicy.partnerCover.aspectRatio,
        metal,
      );
      return SizedBox.fromSize(
        size: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // One thing to a screen reader; the heart stays a button apart.
            Positioned.fill(child: MergeSemantics(child: _body(g, metal))),
            if (card.favorite != null)
              PositionedDirectional(
                top: g.frame.top + 3 * g.scale,
                end: g.frame.left + metal.rim * g.scale,
                child: Material(
                  type: MaterialType.transparency,
                  child: _FavoriteButton(
                    favorite: card.favorite!,
                    onTap: card.onFavoriteTap,
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _body(PartnerTierCardGeometry g, PartnerTierMetal metal) => Semantics(
    label: PartnerTierFrame.semanticLabel(tier),
    child: Stack(
      children: [
        Positioned.fill(child: RepaintBoundary(child: _metalWork(g, metal))),
        _tab(g, metal),
        if (card.discountPercent > 0) _discount(g, metal),
        _texts(g, metal),
        // Over the metal, so a press can be seen.
        Positioned.fromRect(
          rect: g.panel,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: card.onTap,
              borderRadius: BorderRadius.circular(g.radius),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _metalWork(PartnerTierCardGeometry g, PartnerTierMetal metal) => Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(painter: PartnerTierGlowPainter(tier)),
      ClipRRect(
        clipper: PartnerTierPictureClipper(g),
        child: Stack(
          children: [
            Positioned(
              top: g.frame.top,
              left: 0,
              right: 0,
              height: g.pictureHeight - g.frame.top,
              child: PartnerCoverImage(
                partner: card.partner,
                fit: JovxMediaPolicy.partnerCover.fit,
                iconGradient: LinearGradient(
                  colors: [metal.frame[1], metal.frame[3], metal.frame[1]],
                ),
              ),
            ),
          ],
        ),
      ),
      CustomPaint(
        key: ValueKey('partner-tier-card-${tier.name}'),
        painter: PartnerTierCardPainter(tier, pictureHeight: g.pictureHeight),
      ),
    ],
  );

  /// The tier's name. A screen reader hears it from the card's own label.
  Widget _tab(PartnerTierCardGeometry g, PartnerTierMetal metal) {
    final s = g.scale;
    final side = (tier == PartnerTier.gold ? 15 : 7) * s;
    return Positioned.fromRect(
      rect: Rect.fromLTRB(
        g.tab.left + side,
        g.tab.top + (metal.bar > 0 ? .8 : 0) * s,
        g.tab.right - side,
        g.tab.bottom - 4.2 * s,
      ),
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _tabText,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: metal.label,
              fontSize: 11 * s,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  /// The discount, its middle on the seam, on the end side.
  Widget _discount(PartnerTierCardGeometry g, PartnerTierMetal metal) {
    // Capped, so on a wide card the pill stays clear of the name.
    final s = math.min(g.scale, 1.3);
    final width = 42 * s, height = 20 * s, end = 14 * s;
    return PositionedDirectional(
      end: end,
      top: g.seamAt(end + width / 2) - height / 2,
      width: width,
      height: height,
      child: DecoratedBox(
        key: const Key('partner-card-discount'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [metal.light, metal.frame[1], metal.light],
          ),
          borderRadius: BorderRadius.circular(JovxRadii.pill),
          border: Border.all(color: metal.edge, width: .6 * s),
          boxShadow: [
            BoxShadow(
              color: const Color(0x40000000),
              blurRadius: 2 * s,
              offset: Offset(0, 1 * s),
            ),
          ],
        ),
        child: Container(
          margin: EdgeInsets.all(1.8 * s),
          padding: EdgeInsets.symmetric(horizontal: 4 * s),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: PartnerTierCardPainter.green,
            borderRadius: BorderRadius.circular(JovxRadii.pill),
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxOrnamentTextScale,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${partnerCardPercent(card.discountPercent)}%',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: const Color(0xFFFFF9EE),
                  fontSize: 12 * s,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _texts(PartnerTierCardGeometry g, PartnerTierMetal metal) =>
      Positioned(
        top: g.pictureHeight + 8,
        left: 13 * g.scale,
        right: 13 * g.scale,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JovxPartnerCard._text(
              card.partner.name,
              JovxPartnerCard._nameSize,
              JovxPartnerCard._nameHeight,
              const TextStyle(
                color: JovxColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            _subtitle(metal),
            if (card.ratingLine)
              PartnerRatingLine(
                average: card.ratingAverage,
                count: card.ratingCount,
                alignment: AlignmentDirectional.centerStart,
                starColor: JovxColors.evergreen,
                countColor: metal.muted,
              ),
          ],
        ),
      );

  /// «الجمال · 3.1 كم». When the line is short of room the category is cut
  /// before the distance.
  Widget _subtitle(PartnerTierMetal metal) {
    Widget text(String value, {String? spoken}) => Text(
      value,
      semanticsLabel: spoken,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      strutStyle: const StrutStyle(
        fontSize: JovxPartnerCard._subtitleSize,
        height: JovxPartnerCard._subtitleHeight,
        forceStrutHeight: true,
      ),
      style: TextStyle(
        color: metal.muted,
        fontSize: JovxPartnerCard._subtitleSize,
        height: JovxPartnerCard._subtitleHeight,
        fontWeight: FontWeight.w500,
      ),
    );
    final km = card.distanceKm;
    if (km == null) return text(card.subtitle);
    final distance = partnerDistanceText(km);
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          if (card.subtitle.isNotEmpty) Flexible(child: text(card.subtitle)),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth * .75),
            child: KeyedSubtree(
              key: const Key('partner-card-distance'),
              child: text(
                card.subtitle.isEmpty ? distance : ' · $distance',
                spoken: JovxPartnersPageStrings.distanceAway(distance),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
