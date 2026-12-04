import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/domain/partner_ratings_repository.dart';
import 'package:jovx_flutter_clean/features/partner_ratings/presentation/partner_ratings_section.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_offer_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../partner_ratings/fake_partner_ratings_repository.dart';

class _GuestController extends JovxController {
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> loadExperience({bool force = false}) async {}
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

PartnerSummary _partner({
  String phone = '0933000000',
  bool hasBranch = true,
  List<PartnerOffer> offers = const [],
}) =>
    PartnerSummary(
      id: 'p1',
      slug: 'p1',
      name: 'ناصيف',
      category: 'التسوق',
      discount: 15,
      imageUrl: '',
      description: '',
      location: 'الحسكة',
      featured: false,
      phone: phone,
      offers: offers,
      branches: [
        if (hasBranch)
          PartnerBranch(
            id: 'b1',
            name: 'الفرع الرئيسي',
            city: 'الحسكة',
            address: 'مقابل جوفكس',
            latitude: 36.5,
            longitude: 40.7,
          ),
      ],
    );

Future<void> _pump(
  WidgetTester tester,
  PartnerSummary partner, {
  String? springPartnerId,
  PartnerRatingsRepository? ratings,
}) async {
  SharedPreferences.setMockInitialValues({});
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    channel,
    (_) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = _GuestController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PartnerDetailsScreen(
          controller: controller,
          partner: partner,
          springPartnerId: springPartnerId,
          ratingsRepository: ratings,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('call and directions sit under the partner, not at the bottom', (
    tester,
  ) async {
    await _pump(tester, _partner());
    expect(find.text('استخدم بطاقتي'), findsNothing);
    final row = find.byKey(const Key('partner-reach-row'));
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('اتصال')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('الاتجاهات')),
      findsOneWidget,
    );
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.bottomNavigationBar, isNull);
    // The row comes right after the partner header, above the tabs.
    expect(
      tester.getTopLeft(row).dy,
      lessThan(tester.getTopLeft(find.text('نظرة عامة')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  PartnerOffer offer(String id, {int minBill = 0}) => PartnerOffer(
    id: id,
    branchId: 'b1',
    name: '',
    discount: 15,
    minBillSyp: minBill,
    maxDiscountSyp: 0,
    startsAt: null,
    endsAt: null,
    usageLimitPerMember: 1,
  );

  testWidgets('one offer is one card of titled groups, in ل.س', (
    tester,
  ) async {
    await _pump(tester, _partner(offers: [offer('o1', minBill: 50000)]));
    final card = find.byKey(const ValueKey('partner-offer-o1'));
    expect(card, findsOneWidget);
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));
    expect(inCard('الشروط'), findsOneWidget);
    expect(inCard('مرة لكل عضو'), findsOneWidget);
    expect(inCard('الفرع الرئيسي'), findsOneWidget);
    expect(inCard('ما يشمله الخصم'), findsOneWidget);
    expect(find.textContaining('SYP'), findsNothing);
    expect(find.text('تفاصيل وشروط الخصم'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with several offers what they cover follows once at the end', (
    tester,
  ) async {
    await _pump(tester, _partner(offers: [offer('o1'), offer('o2')]));
    expect(find.byKey(const ValueKey('partner-offer-o1')), findsOneWidget);
    expect(find.byKey(const ValueKey('partner-offer-o2')), findsOneWidget);
    expect(find.text('ما يشمله الخصم'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PartnerOfferNotes),
        matching: find.text('ما يشمله الخصم'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a phone or a branch there is no row', (tester) async {
    await _pump(tester, _partner(phone: '', hasBranch: false));
    expect(find.byKey(const Key('partner-reach-row')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ratings show in the overview when the Spring partner is '
      'known', (tester) async {
    final ratings = FakePartnerRatingsRepository(
      all: [ratingItem(1), ratingItem(2, stars: 4)],
    );
    await _pump(tester, _partner(), springPartnerId: 'sp1', ratings: ratings);

    final section = find.byType(PartnerRatingsSection);
    await tester.scrollUntilVisible(
      section,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(section, findsOneWidget);
    expect(find.byKey(const Key('partner-ratings-summary')), findsOneWidget);
    expect(find.text('عضو 1'), findsOneWidget);
    expect(ratings.ratingCalls.single, (offset: 0, limit: 20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('no ratings section without the Spring partner id', (
    tester,
  ) async {
    final ratings = FakePartnerRatingsRepository(all: [ratingItem(1)]);
    await _pump(tester, _partner(), ratings: ratings);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pump();
    expect(find.byType(PartnerRatingsSection), findsNothing);
    expect(ratings.ratingCalls, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
