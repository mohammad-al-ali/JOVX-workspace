import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partners_page_strings.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart' show PartnerTier;
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_favourites_repository.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../partner_ratings/fake_partner_ratings_repository.dart';

class _Hearts implements PartnerFavouritesRepository {
  _Hearts(this.marked);
  final Set<String> marked;
  final sets = <(String, bool)>[];
  int reads = 0;
  Object? failWith;

  @override
  Future<Set<String>> ids() async {
    reads++;
    return {...marked};
  }

  @override
  Future<void> set(String partnerId, {required bool favourite}) async {
    sets.add((partnerId, favourite));
    final error = failWith;
    if (error != null) throw error;
    favourite ? marked.add(partnerId) : marked.remove(partnerId);
  }
}

/// A partner with no product at all.
class _NoProducts implements StoreProductsSource {
  @override
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0, int? seed}) async =>
      const HomeOfferPage([], total: 0);

  @override
  Future<List<StoreCategory>> categories() async => const [];
}

class _Controller extends JovxController {
  _Controller(PartnerFavouritesRepository hearts, {required this.signedIn})
    : super(partnerFavouritesRepo: hearts);

  final bool signedIn;

  @override
  bool get loggedIn => signedIn;

  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

PartnerSummary _partner() => PartnerSummary(
  id: 'legacy-1',
  slug: 'p1',
  name: 'ناصيف',
  category: 'التسوق',
  discount: 15,
  defaultDiscount: 15,
  imageUrl: '',
  description: '',
  location: 'الحسكة',
  featured: false,
  phone: '0933000000',
  branches: [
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

Future<_Controller> _pump(
  WidgetTester tester,
  _Hearts hearts, {
  bool signedIn = true,
  String? springPartnerId = 'spring-1',
  PartnerPageViewer viewer = PartnerPageViewer.member,
  PartnerTier? tier,
  StoreProductsSource? source,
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
  final controller = _Controller(hearts, signedIn: signedIn);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PartnerDetailsScreen(
          controller: controller,
          partner: _partner(),
          springPartnerId: springPartnerId,
          ratingsRepository: FakePartnerRatingsRepository(),
          viewer: viewer,
          productsSource: source,
          tier: tier,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return controller;
}

const _add = 'إضافة إلى المفضلة';
const _remove = 'إزالة من المفضلة';

void main() {
  testWidgets('a member sees the heart, the member wording and the rate button', (tester) async {
    await _pump(tester, _Hearts({}));
    expect(find.byTooltip(_add), findsOneWidget);
    expect(find.text('خصمك هنا'), findsOneWidget);
    expect(find.byKey(const Key('partner-rating-open')), findsOneWidget);
  });

  testWidgets('the partner on its own page sees none of what is meant for members', (tester) async {
    await _pump(tester, _Hearts({}), viewer: PartnerPageViewer.owner);
    expect(find.byTooltip(_add), findsNothing);
    expect(find.byTooltip(_remove), findsNothing);
    expect(find.text('خصمك هنا'), findsNothing);
    expect(find.text('خصم الأعضاء عندك'), findsOneWidget);
    expect(find.textContaining('تأكد من الشريك'), findsNothing);
    expect(find.byKey(const Key('partner-rating-open')), findsNothing);
    expect(find.byKey(const Key('partner-ratings-section')), findsOneWidget, reason: 'the ratings themselves stay');
  });

  testWidgets('the member preview looks like the member page but its buttons only say it is a preview', (tester) async {
    final hearts = _Hearts({});
    await _pump(tester, hearts, signedIn: false, viewer: PartnerPageViewer.memberPreview);
    expect(find.text('خصمك هنا'), findsOneWidget);
    expect(find.byKey(const Key('partner-rating-open')), findsOneWidget);
    await tester.tap(find.byTooltip(_add));
    await tester.pump();
    expect(find.text(JovxPartnersPageStrings.previewOnly), findsOneWidget);
    expect(hearts.sets, isEmpty, reason: 'nothing is saved from a preview');
    expect(find.text(JovxGuestGateStrings.sheetTitle), findsNothing, reason: 'no sign-in sheet in a preview');
  });

  testWidgets('the partner sees the «المتجر» tab with no product, and the approval explanation', (tester) async {
    await _pump(tester, _Hearts({}), viewer: PartnerPageViewer.owner, source: _NoProducts());
    expect(find.text('المتجر'), findsOneWidget);
    await tester.tap(find.text('المتجر'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('partner-owner-no-products')), findsOneWidget);
  });

  testWidgets('a member also sees the «المتجر» tab with no product, with a plain explanation', (tester) async {
    await _pump(tester, _Hearts({}), source: _NoProducts());
    expect(find.text('المتجر'), findsOneWidget);
    await tester.tap(find.text('المتجر'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('partner-no-products')), findsOneWidget);
    expect(find.text(JovxPartnersPageStrings.noProductsTitle), findsOneWidget);
    expect(find.textContaining('الإدارة'), findsNothing, reason: 'the approval wording is the partner\'s');
  });

  testWidgets('a tiered partner\'s head is the tier card, not the old ornate frame', (tester) async {
    await _pump(tester, _Hearts({}), tier: PartnerTier.gold);
    expect(find.byKey(const Key('partner-tier-hero')), findsOneWidget);
    expect(find.byKey(const ValueKey('partner-tier-card-gold')), findsOneWidget);
    expect(find.byKey(const ValueKey('partner-tier-frame-gold')), findsNothing);
  });
}
