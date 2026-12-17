import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_featured_partners_controller.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_featured_partners_section.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_rating_badge.dart';
import 'package:jovx_flutter_clean/features/partners/domain/featured_partners.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_favourites_repository.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_favourites_controller.dart';

class _Featured implements FeaturedPartnersRepository {
  _Featured(this.answer, {this.fails = false, this.answerFor});
  final List<FeaturedPartner> answer;
  final bool fails;

  /// An answer that depends on the position asked with, like the server's
  /// distances do.
  final List<FeaturedPartner> Function(double? latitude, double? longitude)?
  answerFor;
  final limits = <int>[];

  @override
  Future<List<FeaturedPartner>> featured({
    int limit = 6,
    double? latitude,
    double? longitude,
  }) async {
    limits.add(limit);
    if (fails) throw StateError('offline');
    return answerFor?.call(latitude, longitude) ?? answer;
  }
}

FeaturedPartner _partner(
  String id,
  PartnerTier tier, {
  int stores = 1,
  String? partnerId,
  double? average,
  int ratings = 0,
  int? distanceMeters,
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
        distanceMeters: distanceMeters,
      ),
      storeCount: stores,
    );

/// The server's hearts of the signed-in account.
class _Hearts implements PartnerFavouritesRepository {
  _Hearts(this.marked);
  final Set<String> marked;
  final sets = <(String, bool)>[];

  @override
  Future<Set<String>> ids() async => {...marked};

  @override
  Future<void> set(String partnerId, {required bool favourite}) async {
    sets.add((partnerId, favourite));
    favourite ? marked.add(partnerId) : marked.remove(partnerId);
  }
}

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
  PartnerFavouritesController? favourites,
  VoidCallback? onSignedOutHeartTap,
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
                favourites: favourites,
                onSignedOutHeartTap: onSignedOutHeartTap,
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

Future<PartnerFavouritesController> _loaded(
  _Hearts server, {
  String? account = 'member',
}) async {
  final favourites = PartnerFavouritesController(
    repository: server,
    account: () => account,
  );
  addTearDown(favourites.dispose);
  await favourites.load();
  return favourites;
}

void main() {
  group('hearts', () {
    Finder heartOf(String id) => find.descendant(
      of: find.byKey(ValueKey('home-featured-$id')),
      matching: find.byKey(const Key('partner-card-favorite')),
    );

    bool filled(WidgetTester tester, String id) =>
        tester
            .widget<Icon>(
              find.descendant(of: heartOf(id), matching: find.byType(Icon)),
            )
            .icon ==
        Icons.favorite_rounded;

    testWidgets('each heart follows the favourite partner ids', (
      tester,
    ) async {
      final favourites = await _loaded(_Hearts({'spring-s'}));
      await _pump(
        tester,
        _Featured([
          _partner('g', PartnerTier.gold, partnerId: 'spring-g'),
          _partner('s', PartnerTier.silver, partnerId: 'spring-s'),
        ]),
        favourites: favourites,
      );
      expect(filled(tester, 'g'), isFalse);
      expect(filled(tester, 's'), isTrue);
    });

    testWidgets('a tap goes through the controller and the heart turns', (
      tester,
    ) async {
      final server = _Hearts({});
      final favourites = await _loaded(server);
      await _pump(
        tester,
        _Featured([_partner('g', PartnerTier.gold, partnerId: 'spring-g')]),
        favourites: favourites,
      );
      await tester.tap(heartOf('g'));
      await tester.pump();
      expect(filled(tester, 'g'), isTrue);
      await tester.pump();
      expect(server.sets, [('spring-g', true)]);
      expect(favourites.isFavourite('spring-g'), isTrue);

      await tester.tap(heartOf('g'));
      await tester.pump();
      await tester.pump();
      expect(server.sets.last, ('spring-g', false));
      expect(filled(tester, 'g'), isFalse);
    });

    testWidgets('the hearts follow a list that arrives later', (tester) async {
      final server = _Hearts({'spring-g'});
      final favourites = PartnerFavouritesController(
        repository: server,
        account: () => 'member',
      );
      addTearDown(favourites.dispose);
      await _pump(
        tester,
        _Featured([_partner('g', PartnerTier.gold, partnerId: 'spring-g')]),
        favourites: favourites,
      );
      expect(filled(tester, 'g'), isFalse);
      await favourites.load();
      await tester.pump();
      expect(filled(tester, 'g'), isTrue);
    });

    testWidgets('a guest sees the hearts but cannot press them', (tester) async {
      final server = _Hearts({'spring-g'});
      final favourites = await _loaded(server, account: null);
      await _pump(
        tester,
        _Featured([_partner('g', PartnerTier.gold, partnerId: 'spring-g')]),
        favourites: favourites,
      );
      expect(heartOf('g'), findsOneWidget);
      expect(filled(tester, 'g'), isFalse);
      expect(tester.widget<InkWell>(heartOf('g')).onTap, isNull);
      expect(server.sets, isEmpty);
    });

    testWidgets('a visitor\'s heart opens the gate callback and asks nothing',
        (tester) async {
      final server = _Hearts({});
      final favourites = await _loaded(server, account: null);
      var gate = 0;
      await _pump(
        tester,
        _Featured([_partner('g', PartnerTier.gold, partnerId: 'spring-g')]),
        favourites: favourites,
        onSignedOutHeartTap: () => gate++,
      );
      await tester.tap(heartOf('g'));
      expect(gate, 1);
      expect(server.sets, isEmpty);
    });

    testWidgets('a partner the server sent without its Spring id has no heart',
        (tester) async {
      final favourites = await _loaded(_Hearts({}));
      await _pump(
        tester,
        _Featured([
          _partner('g', PartnerTier.gold, partnerId: 'spring-g'),
          _partner('s', PartnerTier.silver),
        ]),
        favourites: favourites,
      );
      expect(heartOf('g'), findsOneWidget);
      expect(heartOf('s'), findsNothing);
    });

    testWidgets('without the favourites there are no hearts', (tester) async {
      await _pump(
        tester,
        _Featured([_partner('g', PartnerTier.gold, partnerId: 'spring-g')]),
      );
      expect(find.byKey(const Key('partner-card-favorite')), findsNothing);
    });
  });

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
    // Each in its tier's metal card, with the tier's name on the tab.
    for (final tier in ['gold', 'silver', 'bronze']) {
      expect(find.byKey(ValueKey('partner-tier-card-$tier')), findsOneWidget);
    }
    for (final name in ['ذهبي', 'فضي', 'برونزي']) {
      expect(find.text(name), findsOneWidget);
    }

    // The same line as on the Partners page: the category (no distance
    // without a location).
    expect(find.text('الطعام'), findsNWidgets(3));
    expect(find.text('20%'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a card that knows the distance shows it after the category', (
    tester,
  ) async {
    await _pump(
      tester,
      _Featured([
        _partner('g', PartnerTier.gold, distanceMeters: 1200),
        _partner('s', PartnerTier.silver, distanceMeters: 850),
        _partner('b', PartnerTier.bronze),
      ]),
    );
    expect(find.byKey(const Key('partner-card-distance')), findsNWidgets(2));
    expect(find.text(' · 1.2 كم'), findsOneWidget);
    expect(find.text(' · 850 م'), findsOneWidget);
    expect(find.text('الطعام'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the cards show the server\'s distance once the position is '
      'known, and not before', (tester) async {
    final repository = _Featured(
      const [],
      answerFor: (latitude, longitude) => [
        _partner(
          'g',
          PartnerTier.gold,
          distanceMeters: latitude == null ? null : 1200,
        ),
        _partner(
          's',
          PartnerTier.silver,
          distanceMeters: latitude == null ? null : 850,
        ),
      ],
    );
    final controller = await _pump(tester, repository);
    expect(find.byKey(const Key('partner-card-distance')), findsNothing);
    expect(find.textContaining('كم'), findsNothing);

    await controller.moveTo((latitude: 33.5, longitude: 36.3));
    await tester.pump();
    expect(find.byKey(const Key('partner-card-distance')), findsNWidgets(2));
    expect(find.text(' · 1.2 كم'), findsOneWidget);
    expect(find.text(' · 850 م'), findsOneWidget);
    // The strip is the same strip: same partners, same order.
    expect(
      tester
          .widgetList<Text>(find.textContaining('شريك '))
          .map((text) => text.data),
      ['شريك g', 'شريك s'],
    );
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

  testWidgets('the metal covers the whole card', (tester) async {
    await _pump(tester, _Featured([_partner('g', PartnerTier.gold)]));
    final card = tester.getRect(find.byKey(const ValueKey('home-featured-g')));
    final frame = tester.getRect(
      find.byKey(const ValueKey('partner-tier-card-gold')),
    );
    expect(frame, card);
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
