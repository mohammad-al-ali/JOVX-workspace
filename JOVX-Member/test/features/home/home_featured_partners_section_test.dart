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
  final limits = <int>[];

  @override
  Future<List<FeaturedPartner>> featured({int limit = 6}) async {
    limits.add(limit);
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
  void Function(
    PartnerSummary partner,
    String? springPartnerId,
    PartnerTier? tier,
  )?
  onTap,
  VoidCallback? onSeeAll,
  double width = 390,
  double textScale = 1,
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final controller = HomeFeaturedPartnersController(repository: repository);
  addTearDown(controller.dispose);
  await controller.load();
  tester.view.physicalSize = Size(width, 800);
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
                onPartnerTap: onTap ?? (_, _, _) {},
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
  testWidgets('three partners swipe like the discounts strip, with dots', (
    tester,
  ) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold),
        _partner('s', PartnerTier.gold),
        _partner('b', PartnerTier.gold),
      ]),
      width: 375,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-strip-dot-active-0')), findsOneWidget);
    expect(find.byKey(const Key('home-strip-dot-1')), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('home-featured-strip')),
      const Offset(200, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-strip-dot-active-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two partners that fit side by side need no dots', (
    tester,
  ) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold),
        _partner('s', PartnerTier.gold),
      ]),
      width: 375,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-strip-dot-active-0')), findsNothing);
  });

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
    // A frame per tier around the picture, and no tier pill or label.
    for (final tier in ['gold', 'silver', 'bronze']) {
      expect(find.byKey(ValueKey('partner-tier-frame-$tier')), findsOneWidget);
    }
    expect(find.text('ذهبي'), findsNothing);

    // The same line as on the Partners page: the category (no distance
    // without a location).
    expect(find.text('الطعام'), findsNWidgets(3));
    expect(find.text('20%'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a rated partner shows its average and count under the name', (
    tester,
  ) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold, average: 4.26, ratings: 27),
        _partner('s', PartnerTier.silver),
      ]),
    );
    final rated = find.byKey(const ValueKey('home-featured-g'));
    final badge = find.descendant(
      of: rated,
      matching: find.byType(PartnerRatingBadge),
    );
    expect(
      find.descendant(of: badge, matching: find.text('4.3')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: badge, matching: find.text('(27)')),
      findsOneWidget,
    );
    // Under the name, so below the picture and not on it.
    expect(
      tester.getRect(badge).top,
      greaterThanOrEqualTo(tester.getRect(find.text('شريك g')).bottom),
    );
    // The unrated partner keeps the line, empty: one height for the strip.
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(find.byKey(const Key('partner-rating-line')), findsNWidgets(2));
    expect(
      tester.getSize(find.byKey(const ValueKey('home-featured-s'))).height,
      tester.getSize(rated).height,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a strip without ratings has no rating line', (tester) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold),
        _partner('s', PartnerTier.silver),
      ]),
    );
    expect(find.byKey(const Key('partner-rating-line')), findsNothing);
    expect(find.byType(PartnerRatingBadge), findsNothing);
  });

  for (final (width, scale) in const [(338.0, 1.0), (390.0, 1.3), (338.0, 1.3)]) {
    for (final rated in const [true, false]) {
      testWidgets('the card does not overflow at $width px, text scale $scale, '
          '${rated ? 'with' : 'without'} a rating', (tester) async {
        const long = 'مطعم الشام الكبير للمأكولات الشرقية والغربية والحلويات';
        await _pump(
          tester,
          _Featured([
            FeaturedPartner(
              store: DirectoryStore(
                id: 'g',
                name: long,
                category: 'الطعام',
                discountPercent: 12.5,
                tier: PartnerTier.bronze,
                ratingAverage: rated ? 4.26 : null,
                ratingCount: rated ? 12345 : 0,
              ),
              storeCount: 11,
            ),
          ]),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final card = find.byKey(const ValueKey('home-featured-g'));
        final box = tester.getRect(card);
        final name = find.text(long);
        expect(tester.widget<Text>(name).overflow, TextOverflow.ellipsis);
        final badge = find.byType(PartnerRatingBadge);
        if (rated) {
          final rect = tester.getRect(badge);
          expect(rect.width, greaterThan(0));
          expect(rect.left, greaterThanOrEqualTo(box.left));
          expect(rect.right, lessThanOrEqualTo(box.right));
          expect(rect.bottom, lessThanOrEqualTo(box.bottom));
          expect(rect.top, greaterThanOrEqualTo(tester.getRect(name).bottom));
          // From the start of the line: the right side in Arabic.
          expect(
            box.right - rect.right,
            lessThanOrEqualTo(rect.left - box.left),
          );
          expect(find.text('(12345)'), findsOneWidget);
        } else {
          expect(badge, findsNothing);
        }
      });
    }
  }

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

  testWidgets('Home asks the server for three partners at most', (
    tester,
  ) async {
    final repository = _Featured([_partner('g', PartnerTier.gold)]);
    await _pump(tester, repository);
    expect(repository.limits, [3]);
  });

  testWidgets('the frame lies on the picture, inside the card', (tester) async {
    await _pump(tester, _Featured([_partner('g', PartnerTier.gold)]));
    final card = tester.getRect(find.byKey(const ValueKey('home-featured-g')));
    final frame = tester.getRect(
      find.byKey(const ValueKey('partner-tier-frame-gold')),
    );
    expect(card.contains(frame.topLeft), isTrue);
    expect(frame.width, card.width);
    expect(frame.bottom, lessThan(tester.getRect(find.text('شريك g')).top));
  });

  testWidgets('a card opens the matching catalog partner with its tier; view '
      'all asks for the list', (tester) async {
    PartnerSummary? opened;
    String? openedPartnerId;
    PartnerTier? openedTier;
    var seeAll = 0;
    await _pump(
      tester,
      _Featured([_partner('g', PartnerTier.gold, partnerId: 'spring-g')]),
      legacy: [_legacy('g', 'شريك g')],
      onTap: (partner, springPartnerId, tier) {
        opened = partner;
        openedPartnerId = springPartnerId;
        openedTier = tier;
      },
      onSeeAll: () => seeAll++,
    );
    await tester.tap(find.text('شريك g'));
    expect(opened?.id, 'legacy-g');
    // The ratings need the Spring partner, not the legacy one.
    expect(openedPartnerId, 'spring-g');
    expect(openedTier, PartnerTier.gold);
    await tester.tap(find.byKey(const Key('home-featured-all')));
    expect(seeAll, 1);
  });
}
