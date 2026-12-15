import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/jovx_partner_card.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_tier_card_painter.dart';

const _partner = PartnerSummary(
  id: 'p1',
  slug: 'p1',
  name: 'مطعم الشام للمأكولات الشرقية والغربية',
  category: 'الطعام',
  discount: 15,
  imageUrl: '',
  description: '',
  location: '',
  featured: false,
);

/// The metal of any tier's card.
final _metalCard = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is PartnerTierCardPainter,
);

Future<void> _pump(
  WidgetTester tester,
  JovxPartnerCard card, {
  double width = 166,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: Builder(
                builder: (context) => SizedBox(
                  width: width,
                  height: JovxPartnerCard.heightFor(
                    width,
                    MediaQuery.textScalerOf(context),
                    ratingLine: card.ratingLine,
                  ),
                  child: card,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('one width and one line rule for every partner card', () {
    expect(JovxPartnerCard.widthFor(375), (375 - 32 - 10) / 2);
    expect(JovxPartnerCard.widthFor(320), 320 - 32);
  });

  testWidgets('shows name, line, discount and opens on tap', (tester) async {
    var opened = 0;
    await _pump(
      tester,
      JovxPartnerCard(
        partner: _partner,
        discountPercent: 12.5,
        subtitle: 'الطعام',
        onTap: () => opened++,
      ),
    );

    expect(find.text(_partner.name), findsOneWidget);
    expect(find.text('الطعام'), findsOneWidget);
    expect(find.text('12.5%'), findsOneWidget);
    expect(find.byKey(const Key('partner-card-favorite')), findsNothing);
    expect(_metalCard, findsNothing);

    await tester.tap(find.text(_partner.name));
    expect(opened, 1);
  });

  testWidgets('the heart toggles without opening the partner', (tester) async {
    var opened = 0, hearted = 0;
    await _pump(
      tester,
      JovxPartnerCard(
        partner: _partner,
        discountPercent: 15,
        subtitle: '',
        favorite: true,
        onFavoriteTap: () => hearted++,
        onTap: () => opened++,
      ),
    );

    expect(find.bySemanticsLabel('إزالة من المفضلة'), findsOneWidget);
    await tester.tap(find.byKey(const Key('partner-card-favorite')));
    expect(hearted, 1);
    expect(opened, 0);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    for (final width in [154.0, 166.0, 280.0]) {
      testWidgets('fits heightFor at width $width and text x$scale', (
        tester,
      ) async {
        await _pump(
          tester,
          JovxPartnerCard(
            partner: _partner,
            tier: PartnerTier.silver,
            discountPercent: 15,
            subtitle: 'الطعام · ثلاثة فروع في المدينة',
            ratingAverage: 4.6,
            ratingCount: 38,
            ratingLine: true,
            favorite: false,
            onFavoriteTap: () {},
            onTap: () {},
          ),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('distance capsule', () {
    const capsule = Key('partner-card-distance');
    const heart = Key('partner-card-favorite');

    JovxPartnerCard card({
      double? distanceKm,
      bool? favorite,
      double discount = 15,
    }) => JovxPartnerCard(
      partner: _partner,
      discountPercent: discount,
      subtitle: 'الطعام',
      distanceKm: distanceKm,
      favorite: favorite,
      onFavoriteTap: favorite == null ? null : () {},
      onTap: () {},
    );

    testWidgets('says the kilometres and the metres, apart from the subtitle', (
      tester,
    ) async {
      await _pump(tester, card(distanceKm: 1.2));
      expect(find.byKey(capsule), findsOneWidget);
      expect(find.text('يبعد 1.2 كم'), findsOneWidget);
      // The subtitle is the category only.
      expect(find.text('الطعام'), findsOneWidget);

      await _pump(tester, card(distanceKm: 0.85));
      expect(find.text('يبعد 850 م'), findsOneWidget);

      await _pump(tester, card(distanceKm: 12.4));
      expect(find.text('يبعد 12 كم'), findsOneWidget);
    });

    testWidgets('is absent without a distance', (tester) async {
      await _pump(tester, card());
      expect(find.byKey(capsule), findsNothing);
      expect(find.textContaining('يبعد'), findsNothing);
    });

    testWidgets('does not change the card, its height or its other parts', (
      tester,
    ) async {
      await _pump(tester, card(favorite: false));
      final nameWithout = tester.getRect(find.text(_partner.name));
      final heartWithout = tester.getRect(find.byKey(heart));
      final discountWithout = tester.getRect(find.text('15%'));
      final cardWithout = tester.getRect(find.byType(JovxPartnerCard));

      await _pump(tester, card(favorite: false, distanceKm: 1.2));
      expect(tester.getRect(find.text(_partner.name)), nameWithout);
      expect(tester.getRect(find.byKey(heart)), heartWithout);
      expect(tester.getRect(find.text('15%')), discountWithout);
      expect(tester.getRect(find.byType(JovxPartnerCard)), cardWithout);
    });

    testWidgets('sits on the start side: the right in RTL, the left in LTR', (
      tester,
    ) async {
      await _pump(tester, card(distanceKm: 1.2, favorite: false));
      final rtl = tester.getRect(find.byKey(capsule));
      final cardRect = tester.getRect(find.byType(JovxPartnerCard));
      expect(rtl.right, greaterThan(cardRect.center.dx));
      expect(tester.getRect(find.byKey(heart)).left, lessThan(rtl.left));

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.ltr,
            child: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 166,
                  height: JovxPartnerCard.heightFor(
                    166,
                    TextScaler.noScaling,
                    ratingLine: false,
                  ),
                  child: card(distanceKm: 1.2, favorite: false),
                ),
              ),
            ),
          ),
        ),
      );
      final ltr = tester.getRect(find.byKey(capsule));
      expect(ltr.left, lessThan(tester.getRect(find.byKey(heart)).left));
      expect(
        ltr.right,
        lessThan(tester.getRect(find.byType(JovxPartnerCard)).center.dx + 80),
      );
      expect(
        ltr.center.dx,
        lessThan(tester.getRect(find.byKey(heart)).center.dx),
      );
    });

    // The narrowest two-column card is 147.5 wide (a 337 px screen); 288 is
    // the one-column card on a 320 px screen. Large text.
    for (final width in [147.5, 166.0, 288.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'clear of heart and discount: width $width text x$scale, RTL',
          (tester) async {
            await _pump(
              tester,
              card(distanceKm: 12.4, favorite: true, discount: 12.5),
              width: width,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            final c = tester.getRect(find.byKey(capsule));
            final cardRect = tester.getRect(find.byType(JovxPartnerCard));
            final h = tester.getRect(find.byKey(heart));
            final d = tester.getRect(
              find
                  .ancestor(
                    of: find.text('12.5%'),
                    matching: find.byType(Container),
                  )
                  .first,
            );
            expect(c.overlaps(h), isFalse, reason: 'heart $h capsule $c');
            expect(c.overlaps(d), isFalse, reason: 'discount $d capsule $c');
            // Inside the picture, which is 3/4 of the width high.
            expect(c.left, greaterThanOrEqualTo(cardRect.left));
            expect(c.right, lessThanOrEqualTo(cardRect.right));
            expect(c.top, greaterThanOrEqualTo(cardRect.top));
            expect(c.bottom, lessThanOrEqualTo(cardRect.top + width * 3 / 4));
          },
        );
      }
    }

    testWidgets('without a heart it may use the whole top width', (
      tester,
    ) async {
      await _pump(tester, card(distanceKm: 1.2), width: 147.5);
      expect(tester.takeException(), isNull);
      expect(find.byKey(capsule), findsOneWidget);
    });

    testWidgets('its text is read once, as part of the card', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, card(distanceKm: 1.2, favorite: false));
      // The card's own node merges the discount, the capsule, the name and
      // the category; the heart stays a separate button.
      final node = tester.getSemantics(find.text(_partner.name));
      expect(node.label, contains('يبعد 1.2 كم'));
      expect('يبعد'.allMatches(node.label).length, 1, reason: node.label);
      expect(node.label, contains(_partner.name));
      expect(node.label, contains('الطعام'));
      expect(node.label, isNot(contains('المفضلة')));
      // And nowhere else on the screen.
      var heard = 0;
      void walk(SemanticsNode n) {
        if (n.label.contains('يبعد')) heard++;
        n.visitChildren((child) {
          walk(child);
          return true;
        });
      }

      walk(tester.getSemantics(find.byType(Scaffold)));
      expect(heard, 1);
      handle.dispose();
    });
  });

  group('tier card', () {
    const heart = Key('partner-card-favorite');
    const discount = Key('partner-card-discount');
    const distance = Key('partner-card-distance');

    JovxPartnerCard card(
      PartnerTier? tier, {
      double? distanceKm = 1.2,
      double discount = 15,
      String subtitle = 'الطعام',
      VoidCallback? onTap,
      VoidCallback? onHeart,
    }) => JovxPartnerCard(
      partner: _partner,
      tier: tier,
      discountPercent: discount,
      subtitle: subtitle,
      distanceKm: distanceKm,
      ratingAverage: 4.8,
      ratingCount: 124,
      ratingLine: true,
      favorite: false,
      onFavoriteTap: onHeart ?? () {},
      onTap: onTap ?? () {},
    );

    for (final (tier, name) in [
      (PartnerTier.gold, 'ذهبي'),
      (PartnerTier.silver, 'فضي'),
      (PartnerTier.bronze, 'برونزي'),
    ]) {
      testWidgets('${tier.name}: the metal, the name on the tab, the distance '
          'after the category', (tester) async {
        await _pump(tester, card(tier));
        expect(
          find.byKey(ValueKey('partner-tier-card-${tier.name}')),
          findsOneWidget,
        );
        expect(_metalCard, findsOneWidget);
        expect(find.text(name), findsOneWidget);
        expect(find.text(_partner.name), findsOneWidget);
        expect(find.text('الطعام'), findsOneWidget);
        expect(find.text(' · 1.2 كم'), findsOneWidget);
        expect(find.text('(124)'), findsOneWidget);
        // Not the regular card's capsule.
        expect(find.text('يبعد 1.2 كم'), findsNothing);
      });

      for (final width in [147.5, 166.0, 288.0]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets(
            '${tier.name}: parts stay apart at $width, text x$scale',
            (tester) async {
              await _pump(
                tester,
                card(tier, distanceKm: 12.4, discount: 12.5),
                width: width,
                textScale: scale,
              );
              expect(tester.takeException(), isNull);
              final whole = tester.getRect(find.byType(JovxPartnerCard));
              final percent = tester.getRect(find.byKey(discount));
              final title = tester.getRect(find.text(_partner.name));
              final line = tester.getRect(find.byKey(distance));
              final rating = tester.getRect(
                find.byKey(const Key('partner-rating-line')),
              );
              // The round part of the heart, not its touch square.
              final round = Rect.fromCenter(
                center: tester.getCenter(find.byKey(heart)),
                width: 30,
                height: 30,
              );
              expect(
                percent.overlaps(round),
                isFalse,
                reason: '$percent $round',
              );
              expect(round.overlaps(tester.getRect(find.text(name))), isFalse);
              expect(
                percent.overlaps(title),
                isFalse,
                reason: '$percent $title',
              );
              // On the seam, on the side of the heart.
              expect(percent.center.dx, lessThan(whole.center.dx));
              expect(percent.center.dy, lessThan(width * 3 / 4));
              expect(line.top, greaterThanOrEqualTo(title.bottom));
              expect(line.left, greaterThanOrEqualTo(whole.left));
              expect(rating.bottom, lessThanOrEqualTo(whole.bottom));
            },
          );
        }
      }
    }

    testWidgets('as high as a regular card, the name at the same height', (
      tester,
    ) async {
      await _pump(tester, card(null));
      final size = tester.getSize(find.byType(JovxPartnerCard));
      final name = tester.getTopLeft(find.text(_partner.name)).dy;
      for (final tier in PartnerTier.values) {
        await _pump(tester, card(tier));
        expect(tester.getSize(find.byType(JovxPartnerCard)), size);
        expect(
          tester.getTopLeft(find.text(_partner.name)).dy,
          moreOrLessEquals(name, epsilon: 1.5),
        );
      }
    });

    testWidgets('a long category is cut before the distance', (tester) async {
      await _pump(
        tester,
        card(
          PartnerTier.silver,
          subtitle: 'مواد غذائية وتموينية ومنظفات منزلية',
        ),
        width: 200,
      );
      expect(tester.takeException(), isNull);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(distance),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
    });

    testWidgets('no distance and no discount leave nothing behind', (
      tester,
    ) async {
      await _pump(
        tester,
        card(PartnerTier.gold, distanceKm: null, discount: 0),
      );
      expect(find.byKey(distance), findsNothing);
      expect(find.byKey(discount), findsNothing);
      expect(find.text('الطعام'), findsOneWidget);
    });

    testWidgets('opens on the picture and on the name; the heart is apart', (
      tester,
    ) async {
      var opened = 0, hearted = 0;
      await _pump(
        tester,
        card(PartnerTier.gold, onTap: () => opened++, onHeart: () => hearted++),
      );
      final box = tester.getRect(find.byType(JovxPartnerCard));
      await tester.tapAt(Offset(box.center.dx, box.top + 60));
      await tester.tapAt(tester.getCenter(find.text(_partner.name)));
      expect(opened, 2);
      await tester.tap(find.byKey(heart));
      expect(hearted, 1);
      expect(opened, 2);
    });

    testWidgets('a screen reader hears it as one thing, the tier once', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, card(PartnerTier.gold));
      final node = tester.getSemantics(find.text(_partner.name));
      expect('ذهبي'.allMatches(node.label).length, 1, reason: node.label);
      for (final part in [
        'شريك ذهبي',
        '15%',
        _partner.name,
        'الطعام',
        'يبعد 1.2 كم',
      ]) {
        expect(node.label, contains(part));
      }
      expect(node.label, isNot(contains('المفضلة')));
      handle.dispose();
    });
  });
}
