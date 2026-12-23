import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_offer_sheet.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_products_section.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_modern_widgets.dart';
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
  categoryId: 'c1',
  categoryName: 'وجبات',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
  points: 80,
);

List<HomeOffer> _products(int from, int count) => [
  for (var n = from; n < from + count; n++) _product(n),
];

class _Source implements StoreProductsSource {
  final asked = <(StoreQuery, int)>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  bool offline = false;

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    asked.add((query, offset));
    if (offline) throw StateError('offline');
    return pages[(query, offset)] ?? const HomeOfferPage([], total: 0);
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
  const opening = StoreQuery();

  setUpAll(() async {
    // The app font: the test font is far wider and would wrap any title.
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    await font.load();
  });

  Future<void> pump(WidgetTester tester, _Source source) async {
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
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> openProductsTab(WidgetTester tester) async {
    await tester.tap(find.text('المتجر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('a first read that failed shows the tab with a retry', (
    tester,
  ) async {
    final source = _Source()
      ..offline = true
      ..pages[(opening, 0)] = HomeOfferPage(_products(1, 2), total: 2);
    await pump(tester, source);

    expect(find.text('المتجر'), findsOneWidget);
    await openProductsTab(tester);
    expect(find.byType(JovxStoreProductCard), findsNothing);

    source.offline = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(JovxStoreProductCard), findsNWidgets(2));
    expect(find.text('المتجر'), findsOneWidget);
  });

  testWidgets('a retry answered with no product shows the explanation in the tab', (
    tester,
  ) async {
    final source = _Source()..offline = true;
    await pump(tester, source);
    await openProductsTab(tester);

    source.offline = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('partner-no-products')), findsOneWidget);
    expect(find.byType(PartnerProductsSection), findsNothing);
  });

  testWidgets("a partner's products come from the server, on the Store's cards", (
    tester,
  ) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(_products(1, 3), total: 3);
    await pump(tester, source);

    expect(source.asked, [(opening, 0)]);
    expect(find.text('المتجر'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'the count on the tab');
    expect(find.byType(PartnerProductsSection), findsNothing);

    await openProductsTab(tester);
    expect(find.text('متجر ناصيف'), findsOneWidget);
    expect(find.byKey(const Key('partner-products-count')), findsOneWidget);
    final cards = tester
        .widgetList<JovxStoreProductCard>(find.byType(JovxStoreProductCard))
        .toList();
    expect([for (final card in cards) card.product.id], ['p1', 'p2', 'p3']);

    // Bought at the partner's sale point: the details open, not a cart.
    await tester.tap(find.byKey(const ValueKey('store-product-p1')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeOfferSheet), findsOneWidget);
  });

  testWidgets('a partner without products still has the products tab, with an explanation', (
    tester,
  ) async {
    final source = _Source();
    await pump(tester, source);

    expect(source.asked, [(opening, 0)]);
    expect(find.text('المتجر'), findsOneWidget);
    expect(find.text('نظرة عامة'), findsOneWidget);
    await openProductsTab(tester);
    expect(find.byKey(const Key('partner-no-products')), findsOneWidget);
    expect(find.byType(PartnerProductsSection), findsNothing);
  });

  testWidgets('the server searches, and the tab stays when nothing matches', (
    tester,
  ) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(_products(1, 3), total: 3);
    await pump(tester, source);
    await openProductsTab(tester);

    await tester.enterText(find.byKey(const Key('store-search')), 'zzz');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(source.asked.last, (opening.withText('zzz'), 0));
    expect(find.text('لا توجد نتائج'), findsOneWidget);
    expect(find.text('المتجر'), findsOneWidget);
    expect(
      find.text('3'),
      findsOneWidget,
      reason: 'the tab keeps the count of all the products',
    );

    await tester.tap(find.text('مسح البحث والفلاتر'));
    await tester.pump();
    await tester.pump();
    expect(source.asked.last, (opening, 0));
    expect(find.byKey(const ValueKey('store-product-p1')), findsOneWidget);
  });

  testWidgets('scrolling near the end of the products loads the next page', (
    tester,
  ) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(
        _products(1, 20),
        nextOffset: 20,
        total: 25,
      )
      ..pages[(opening, 20)] = HomeOfferPage(_products(21, 5), total: 25);
    await pump(tester, source);
    expect(
      source.asked,
      [(opening, 0)],
      reason: 'the overview tab asks for no more products',
    );

    await openProductsTab(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
    await tester.pump();
    await tester.pump();
    expect(source.asked, [(opening, 0), (opening, 20)]);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('store-product-p25')), findsOneWidget);
    expect(source.asked.length, 2, reason: 'the list has ended');
  });
}
