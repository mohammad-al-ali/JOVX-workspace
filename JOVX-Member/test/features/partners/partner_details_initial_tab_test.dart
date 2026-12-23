import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_products_section.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _GuestController extends JovxController {
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

HomeOffer _product(int n) => HomeOffer(
  id: 'p$n',
  name: 'منتج $n',
  storeName: 'ناصيف',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
);

/// A products source the test answers when it wants to.
class _Source implements StoreProductsSource {
  final asked = <StoreQuery>[];

  /// What to answer an opening read with; null fails it.
  Completer<HomeOfferPage>? opening;

  /// The answers to searches, in the order they were asked.
  final searches = <Completer<HomeOfferPage>>[];

  @override
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0, int? seed}) {
    asked.add(query);
    if (query.text.isNotEmpty) {
      final gate = Completer<HomeOfferPage>();
      searches.add(gate);
      return gate.future;
    }
    return (opening ??= Completer<HomeOfferPage>()).future;
  }

  @override
  Future<List<StoreCategory>> categories() async => const [];
}

const _partner = PartnerSummary(
  id: 'p1',
  slug: 'p1',
  name: 'ناصيف',
  category: 'التسوق',
  discount: 15,
  imageUrl: '',
  description: '',
  location: 'الحسكة',
  featured: false,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    await font.load();
  });

  Future<void> pump(
    WidgetTester tester,
    _Source source, {
    PartnerPageTab? initialTab,
  }) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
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
        theme: JovxPremiumTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerDetailsScreen(
            controller: controller,
            partner: _partner,
            productsSource: source,
            initialTab: initialTab ?? PartnerPageTab.overview,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> answer(
    WidgetTester tester,
    Completer<HomeOfferPage> gate,
    HomeOfferPage page,
  ) async {
    gate.complete(page);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('the default is the overview, products or not', (tester) async {
    final source = _Source();
    await pump(tester, source);
    await answer(
      tester,
      source.opening!,
      HomeOfferPage([_product(1)], total: 1),
    );
    expect(find.text('المتجر'), findsOneWidget);
    expect(find.byType(PartnerProductsSection), findsNothing);
  });

  testWidgets('the store tab opens as soon as the products are known to '
      'exist', (tester) async {
    final source = _Source();
    await pump(tester, source, initialTab: PartnerPageTab.store);
    // Until then the page is the overview; the store tab is there but not opened.
    expect(find.byType(PartnerProductsSection), findsNothing);
    expect(find.text('المتجر'), findsOneWidget);
    expect(find.text('نظرة عامة'), findsOneWidget);

    await answer(
      tester,
      source.opening!,
      HomeOfferPage([_product(1), _product(2)], total: 2),
    );
    expect(find.byType(PartnerProductsSection), findsOneWidget);
    expect(find.byKey(const ValueKey('store-product-p1')), findsOneWidget);
  });

  testWidgets('a partner with no products stays on the overview, the store tab explains', (
    tester,
  ) async {
    final source = _Source();
    await pump(tester, source, initialTab: PartnerPageTab.store);
    await answer(tester, source.opening!, const HomeOfferPage([], total: 0));
    expect(find.byType(PartnerProductsSection), findsNothing);
    expect(find.text('المتجر'), findsOneWidget);
    expect(find.byKey(const Key('partner-no-products')), findsNothing, reason: 'not opened yet');
    expect(find.text('نظرة عامة'), findsOneWidget);
  });

  testWidgets('a failed first read stays on the overview (the tab shows '
      'with its retry)', (tester) async {
    final source = _Source();
    await pump(tester, source, initialTab: PartnerPageTab.store);
    source.opening!.completeError(StateError('offline'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PartnerProductsSection), findsNothing);
    expect(find.text('المتجر'), findsOneWidget);
  });

  testWidgets('a member who went back to the overview is not pulled back by '
      'later changes of the products', (tester) async {
    final source = _Source();
    await pump(tester, source, initialTab: PartnerPageTab.store);
    await answer(
      tester,
      source.opening!,
      HomeOfferPage([_product(1), _product(2)], total: 2),
    );
    expect(find.byType(PartnerProductsSection), findsOneWidget);

    // A search is on its way, and the member leaves for the overview.
    await tester.enterText(find.byKey(const Key('store-search')), 'قهوة');
    await tester.pump(const Duration(milliseconds: 500));
    expect(source.searches, hasLength(1));
    await tester.tap(find.text('نظرة عامة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PartnerProductsSection), findsNothing);

    // The search answers with products: the page does not move.
    await answer(
      tester,
      source.searches.single,
      HomeOfferPage([_product(3)], total: 1),
    );
    expect(find.byType(PartnerProductsSection), findsNothing);
    expect(find.text('نظرة عامة'), findsOneWidget);

    // The member can still go to the store by hand.
    await tester.tap(find.text('المتجر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PartnerProductsSection), findsOneWidget);
  });
}
