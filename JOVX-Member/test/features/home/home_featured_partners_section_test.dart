import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_featured_partners_controller.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_featured_partners_section.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_rating_badge.dart';
import 'package:jovx_flutter_clean/features/partners/domain/featured_partners.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';

class _Featured implements FeaturedPartnersRepository {
  _Featured(this.answer, {this.fails = false});
  final List<FeaturedPartner> answer;
  final bool fails;

  @override
  Future<List<FeaturedPartner>> featured({int limit = 6}) async {
    if (fails) throw StateError('offline');
    return answer;
  }
}

FeaturedPartner _partner(
  String id,
  PartnerTier tier, {
  int stores = 1,
  String? partnerId,
  double? average,
  int ratings = 0,
}) =>
    FeaturedPartner(
      store: DirectoryStore(
        id: id,
        name: 'شريك $id',
        category: 'الطعام',
        discountPercent: 20,
        tier: tier,
        partnerId: partnerId,
        ratingAverage: average,
        ratingCount: ratings,
      ),
      storeCount: stores,
    );

PartnerSummary _legacy(String id, String name) => PartnerSummary(
  id: 'legacy-$id',
  slug: id,
  name: name,
  category: 'الطعام',
  discount: 10,
  imageUrl: '',
  description: '',
  location: '',
  featured: false,
);

Future<HomeFeaturedPartnersController> _pump(
  WidgetTester tester,
  FeaturedPartnersRepository repository, {
  List<PartnerSummary> legacy = const [],
  void Function(PartnerSummary partner, String? springPartnerId)? onTap,
  VoidCallback? onSeeAll,
}) async {
  final controller = HomeFeaturedPartnersController(repository: repository);
  addTearDown(controller.dispose);
  await controller.load();
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: ListView(
            children: [
              HomeFeaturedPartnersSection(
                controller: controller,
                catalogPartners: legacy,
                onPartnerTap: onTap ?? (_, _) {},
                onSeeAll: onSeeAll ?? () {},
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return controller;
}

void main() {
  testWidgets('shows the partners in the server order with their tiers', (
    tester,
  ) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold, stores: 3),
        _partner('s', PartnerTier.silver),
        _partner('b', PartnerTier.bronze, stores: 2),
      ]),
    );
    expect(find.text('شركاء مميزون'), findsOneWidget);
    final names = tester
        .widgetList<Text>(find.textContaining('شريك '))
        .map((text) => text.data)
        .toList();
    expect(names, ['شريك g', 'شريك s', 'شريك b']);
    expect(find.byKey(const ValueKey('partner-tier-gold')), findsOneWidget);
    expect(find.byKey(const ValueKey('partner-tier-silver')), findsOneWidget);
    expect(find.text('الطعام · 3 فروع'), findsOneWidget);
    expect(find.text('الطعام · فرعان'), findsOneWidget);
    expect(find.text('20%'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a rated partner shows its average and count on the card', (
    tester,
  ) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold, average: 4.26, ratings: 27),
        _partner('s', PartnerTier.silver),
      ]),
    );
    expect(find.byType(PartnerRatingBadge), findsNWidgets(2));
    expect(find.text('4.3'), findsOneWidget);
    // The card is narrow: the count stays out of the badge.
    expect(find.text('(27)'), findsNothing);
    // The unrated partner's badge draws nothing.
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the rating does not cover the discount on the card', (
    tester,
  ) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold, average: 4.26, ratings: 12345),
      ]),
    );
    final rating = tester.getRect(find.byType(PartnerRatingBadge));
    final discount = tester.getRect(
      find.byKey(const Key('home-featured-discount')),
    );
    expect(rating.width, greaterThan(0));
    expect(rating.overlaps(discount), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hidden while there is no featured partner', (tester) async {
    await _pump(tester, _Featured(const []));
    expect(find.byKey(const Key('home-featured-partners')), findsNothing);
    expect(find.text('شركاء مميزون'), findsNothing);
  });

  testWidgets('hidden when the server cannot be reached', (tester) async {
    await _pump(tester, _Featured(const [], fails: true));
    expect(find.byKey(const Key('home-featured-partners')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a card opens the matching catalog partner; view all asks for '
      'the featured list', (tester) async {
    PartnerSummary? opened;
    String? openedPartnerId;
    var seeAll = 0;
    await _pump(
      tester,
      _Featured([_partner('g', PartnerTier.gold, partnerId: 'spring-g')]),
      legacy: [_legacy('g', 'شريك g')],
      onTap: (partner, springPartnerId) {
        opened = partner;
        openedPartnerId = springPartnerId;
      },
      onSeeAll: () => seeAll++,
    );
    await tester.tap(find.text('شريك g'));
    expect(opened?.id, 'legacy-g');
    // The ratings need the Spring partner, not the legacy one.
    expect(openedPartnerId, 'spring-g');
    await tester.tap(find.byKey(const Key('home-featured-all')));
    expect(seeAll, 1);
  });
}
