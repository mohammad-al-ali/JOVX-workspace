import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/ads/domain/sponsored_ads.dart';
import 'package:jovx_flutter_clean/features/ads/presentation/points_ad_slot.dart';

class _Ads implements SponsoredAdsRepository {
  _Ads(this.items);

  List<SponsoredAd> items;
  final asked = <AdSlot>[];

  @override
  Future<List<SponsoredAd>> ads(AdSlot slot) async {
    asked.add(slot);
    return items;
  }

  @override
  Future<void> record(SponsoredAd ad, AdEventKind kind) async {}
}

const _ad = SponsoredAd(id: 'c1', slot: AdSlot.pointsTop, title: 'عرض النقاط', imageUrl: 'http://x/a.jpg');

Future<void> _pump(WidgetTester tester, _Ads ads, {bool family = false, int refreshes = 0}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            PointsAdSlot(
              familyMember: family,
              refreshes: refreshes,
              repository: ads,
              imageBuilder: (ad, loaded) => const SizedBox.expand(),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('asks for the points place and offers a family member the card', (tester) async {
    final ads = _Ads([_ad]);

    await _pump(tester, ads, family: true);

    expect(ads.asked, [AdSlot.pointsTop]);
    expect(find.byKey(PointsAdSlot.buttonKey), findsOneWidget);
  });

  testWidgets('a card holder gets no button', (tester) async {
    await _pump(tester, _Ads([_ad]));

    expect(find.byKey(PointsAdSlot.buttonKey), findsNothing);
  });

  testWidgets('takes no room without an ad, and a refresh asks again', (tester) async {
    final ads = _Ads([]);

    await _pump(tester, ads, family: true);
    expect(tester.getSize(find.byType(PointsAdSlot, skipOffstage: false)).height, 0);

    await _pump(tester, ads, family: true, refreshes: 1);
    expect(ads.asked, hasLength(2));
  });
}
