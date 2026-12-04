import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_featured_partners_controller.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_featured_partners_section.dart';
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

FeaturedPartner _partner(String id, PartnerTier tier, {int stores = 1}) =>
    FeaturedPartner(
      store: DirectoryStore(
        id: id,
        name: 'شريك $id',
        category: 'الطعام',
        discountPercent: 20,
        tier: tier,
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
  ValueChanged<PartnerSummary>? onTap,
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
                onPartnerTap: onTap ?? (_) {},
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
    var seeAll = 0;
    await _pump(
      tester,
      _Featured([_partner('g', PartnerTier.gold)]),
      legacy: [_legacy('g', 'شريك g')],
      onTap: (partner) => opened = partner,
      onSeeAll: () => seeAll++,
    );
    await tester.tap(find.text('شريك g'));
    expect(opened?.id, 'legacy-g');
    await tester.tap(find.byKey(const Key('home-featured-all')));
    expect(seeAll, 1);
  });
}
