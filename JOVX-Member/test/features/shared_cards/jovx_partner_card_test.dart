import 'package:flutter/material.dart';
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
    expect(JovxPartnerCard.subtitleFor(' الطعام ', 1.2), 'الطعام · 1.2 كم');
    expect(JovxPartnerCard.subtitleFor('الطعام', null), 'الطعام');
  });

  testWidgets('shows name, line, discount and opens on tap', (tester) async {
    var opened = 0;
    await _pump(
      tester,
      JovxPartnerCard(
        partner: _partner,
        discountPercent: 12.5,
        subtitle: 'الطعام · 1.2 كم',
        onTap: () => opened++,
      ),
    );

    expect(find.text(_partner.name), findsOneWidget);
    expect(find.text('الطعام · 1.2 كم'), findsOneWidget);
    expect(find.text('12.5%'), findsOneWidget);
    expect(find.byKey(const Key('partner-card-favorite')), findsNothing);
    expect(find.byType(PartnerTierFrame), findsNothing);

    await tester.tap(find.text(_partner.name));
    expect(opened, 1);
  });

  testWidgets('the heart toggles without opening the partner', (
    tester,
  ) async {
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
}
