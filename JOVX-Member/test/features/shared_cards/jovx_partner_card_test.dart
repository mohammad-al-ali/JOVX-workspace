import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/jovx_partner_card.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_tier_frame.dart';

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
    expect(find.byType(PartnerTierFrame), findsNothing);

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

  testWidgets('a tiered partner gets its frame', (tester) async {
    await _pump(
      tester,
      JovxPartnerCard(
        partner: _partner,
        tier: PartnerTier.gold,
        discountPercent: 15,
        subtitle: 'الطعام',
        onTap: () {},
      ),
    );
    expect(find.byType(PartnerTierFrame), findsOneWidget);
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
      PartnerTier? tier,
      bool? favorite,
      double discount = 15,
    }) => JovxPartnerCard(
      partner: _partner,
      tier: tier,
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
    // the one-column card on a 320 px screen. Large text, every tier.
    for (final tier in <PartnerTier?>[null, ...PartnerTier.values]) {
      for (final width in [147.5, 166.0, 288.0]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets(
            'clear of heart, discount and crown: ${tier?.name ?? 'regular'} '
            'width $width text x$scale, RTL',
            (tester) async {
              await _pump(
                tester,
                card(
                  tier: tier,
                  distanceKm: 12.4,
                  favorite: true,
                  discount: 12.5,
                ),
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
              if (tier == PartnerTier.gold) {
                final crownBottom =
                    cardRect.top +
                    PartnerTierFramePainter.crownBottom(
                      Size(width - 2, (width - 2) * 3 / 4),
                    );
                expect(c.top, greaterThanOrEqualTo(crownBottom));
              }
            },
          );
        }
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
}
