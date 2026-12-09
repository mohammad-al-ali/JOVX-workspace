import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart'
    show JovxApiException;
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_offer_sheet.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/presentation/jovx_product_card.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_modern_widgets.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_products_controller.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _MemberController extends _GuestController {
  @override
  bool get loggedIn => true;
}

HomeOffer _product(int n, {bool outOfStock = false, bool favorite = false}) =>
    HomeOffer(
  id: 'p$n',
  name: 'منتج $n',
  storeName: 'متجر $n',
  categoryId: 'c1',
  categoryName: 'وجبات',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
  points: 80,
  outOfStock: outOfStock,
  favorite: favorite,
);

List<HomeOffer> _products(int from, int count) => [
  for (var n = from; n < from + count; n++) _product(n),
];

class _Source implements StoreProductsSource, StoreFavoritesSource {
  final asked = <(StoreQuery, int)>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  final marked = <(String, bool)>[];
  bool fail = false;

  /// What the server answers to a heart, when it refuses.
  Object? refuseFavorite;

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) async {
    marked.add((productId, favorite));
    final error = refuseFavorite;
    if (error != null) throw error;
  }

  @override
  Future<HomeOfferPage> products(StoreQuery query, {int offset = 0}) async {
    asked.add((query, offset));
    if (fail) throw StateError('offline');
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<List<StoreCategory>> categories() async => const [
    StoreCategory(id: 'c1', name: 'وجبات'),
    StoreCategory(id: 'c2', name: 'ملابس'),
  ];
}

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

  Finder heartOf(String id) => find.descendant(
    of: find.byKey(ValueKey('store-product-$id')),
    matching: find.byKey(const Key('product-card-favorite')),
  );

  bool? heart(WidgetTester tester, String id) => tester
      .widget<JovxProductCard>(
        find.descendant(
          of: find.byKey(ValueKey('store-product-$id')),
          matching: find.byType(JovxProductCard),
        ),
      )
      .favorite;

  Future<void> pump(
    WidgetTester tester,
    _Source source, {
    bool member = false,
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
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = member ? _MemberController() : _GuestController();
    addTearDown(controller.dispose);
    final store = StoreProductsController(source: source);
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: StoreScreen(controller: controller, products: store),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('the Store opens on the first page in the server order', (
    tester,
  ) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([
        _product(1),
        _product(2, outOfStock: true),
      ]);
    await pump(tester, source);

    expect(source.asked, [(opening, 0)]);
    final cards = tester
        .widgetList<JovxStoreProductCard>(find.byType(JovxStoreProductCard))
        .toList();
    expect([for (final card in cards) card.product.id], ['p1', 'p2']);
    final first = tester.widget<JovxProductCard>(
      find.descendant(
        of: find.byKey(const ValueKey('store-product-p1')),
        matching: find.byType(JovxProductCard),
      ),
    );
    expect(first.price, 900);
    expect(first.oldPrice, 1000);
    expect(first.points, 80);
    expect(first.favorite, isFalse, reason: 'a guest sees an empty heart');
    expect(first.views, isNull);
    final soldOut = tester.widget<JovxProductCard>(
      find.descendant(
        of: find.byKey(const ValueKey('store-product-p2')),
        matching: find.byType(JovxProductCard),
      ),
    );
    expect(soldOut.outOfStock, isTrue);
    expect(find.byKey(const Key('store-search')), findsOneWidget);
    expect(find.byKey(const Key('store-filter')), findsOneWidget);
    expect(find.byKey(const Key('store-favorites')), findsOneWidget);
    expect(find.text('الكل'), findsOneWidget);
    expect(find.text('ملابس'), findsOneWidget);
  });

  testWidgets('a guest who taps a heart or the favourites button is asked to '
      'sign in', (tester) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([_product(1)]);
    await pump(tester, source);

    await tester.tap(heartOf('p1'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل الدخول مطلوب'), findsOneWidget);
    expect(
      find.textContaining('سلتك'),
      findsNothing,
      reason: 'there is no cart any more',
    );
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('store-favorites')));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل الدخول مطلوب'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    expect(source.marked, isEmpty);
    expect(source.asked, [(opening, 0)], reason: 'the list did not change');
    expect(heart(tester, 'p1'), isFalse);
  });

  testWidgets('a member marks a favourite, opens the favourites and drops '
      'one there', (tester) async {
    const mine = StoreQuery(favoritesOnly: true);
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([
        _product(1, favorite: true),
        _product(2),
      ])
      ..pages[(mine, 0)] = HomeOfferPage([_product(1, favorite: true)]);
    await pump(tester, source, member: true);
    expect(heart(tester, 'p1'), isTrue, reason: 'as the server said');
    expect(heart(tester, 'p2'), isFalse);

    await tester.tap(heartOf('p2'));
    await tester.pump();
    await tester.pump();
    expect(source.marked, [('p2', true)]);
    expect(heart(tester, 'p2'), isTrue);
    expect(find.text('أضيف للمفضلة'), findsOneWidget);

    await tester.tap(find.byKey(const Key('store-favorites')));
    await tester.pump();
    await tester.pump();
    expect(source.asked.last, (mine, 0), reason: 'the server narrows the list');
    expect(find.text('مفضلتي'), findsOneWidget);
    expect(find.byKey(const ValueKey('store-product-p1')), findsOneWidget);
    expect(find.byKey(const ValueKey('store-product-p2')), findsNothing);

    await tester.tap(heartOf('p1'));
    await tester.pump();
    await tester.pump();
    expect(source.marked.last, ('p1', false));
    expect(find.text('أزيل من المفضلة'), findsOneWidget);
    expect(find.byKey(const ValueKey('store-product-p1')), findsNothing);
    expect(find.byKey(const Key('store-favorites-empty')), findsOneWidget);
    expect(find.text('لا توجد منتجات في مفضلتك'), findsOneWidget);

    await tester.tap(find.text('عرض كل المنتجات'));
    await tester.pump();
    await tester.pump();
    expect(source.asked.last, (opening, 0));
    expect(find.byKey(const Key('store-favorites-empty')), findsNothing);
    // The messages leave on their own; let their timers end.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a heart the server refuses turns back and says why', (
    tester,
  ) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([_product(1)])
      ..refuseFavorite = JovxApiException('PRODUCT_NOT_FOUND', status: 404);
    await pump(tester, source, member: true);

    await tester.tap(heartOf('p1'));
    await tester.pump();
    await tester.pump();
    expect(heart(tester, 'p1'), isFalse);
    expect(find.text('هذا المنتج لم يعد متاحًا.'), findsOneWidget);

    source.refuseFavorite = StateError('offline');
    await tester.tap(heartOf('p1'));
    await tester.pump();
    await tester.pump();
    expect(heart(tester, 'p1'), isFalse);
    expect(find.text('تعذر تحديث المفضلة. حاول مرة ثانية.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('scrolling near the end loads the next page, once', (
    tester,
  ) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(_products(1, 20), nextOffset: 20)
      ..pages[(opening, 20)] = HomeOfferPage(_products(21, 20), nextOffset: 40)
      ..pages[(opening, 40)] = HomeOfferPage(_products(41, 3));
    await pump(tester, source);
    expect(source.asked, [
      (opening, 0),
    ], reason: 'the first page fills the screen: nothing more is asked yet');

    final list = find.byType(CustomScrollView);
    await tester.drag(list, const Offset(0, -6000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(source.asked, [(opening, 0), (opening, 20)]);

    await tester.drag(list, const Offset(0, -6000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(list, const Offset(0, -6000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(source.asked, [
      (opening, 0),
      (opening, 20),
      (opening, 40),
    ], reason: 'the list ended: no further page');
    expect(find.byKey(const ValueKey('store-product-p43')), findsOneWidget);
  });

  testWidgets('a next page that fails offers a retry and keeps the list', (
    tester,
  ) async {
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(_products(1, 20), nextOffset: 20)
      ..pages[(opening, 20)] = HomeOfferPage(_products(21, 2));
    await pump(tester, source);

    source.fail = true;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('store-more-retry')), findsOneWidget);
    final askedBefore = source.asked.length;
    await tester.pump(const Duration(seconds: 1));
    expect(
      source.asked.length,
      askedBefore,
      reason: 'a failed page waits for the member',
    );

    source.fail = false;
    await tester.tap(find.byKey(const Key('store-more-retry')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('store-more-retry')), findsNothing);
    expect(source.asked.last, (opening, 20));
  });

  testWidgets('search, a category and the filters ask the server', (
    tester,
  ) async {
    final coffee = opening.withText('قهوة');
    final meals = coffee.withCategory('c1');
    final cheapest = meals.withFilters(
      inStockOnly: true,
      order: StoreOrder.lowestPrice,
    );
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage(_products(1, 4))
      ..pages[(coffee, 0)] = HomeOfferPage([_product(50)])
      ..pages[(meals, 0)] = HomeOfferPage([_product(51)])
      ..pages[(cheapest, 0)] = HomeOfferPage([_product(52)]);
    await pump(tester, source);

    await tester.enterText(find.byKey(const Key('store-search')), 'قهوة');
    await tester.pump(const Duration(milliseconds: 200));
    expect(source.asked.length, 1, reason: 'typing waits for a pause');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(source.asked.last, (coffee, 0));
    expect(find.byKey(const ValueKey('store-product-p50')), findsOneWidget);
    expect(find.text('نتائج البحث'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('store-category-c1')));
    await tester.pump();
    await tester.pump();
    expect(source.asked.last, (meals, 0));

    await tester.tap(find.byKey(const Key('store-filter')));
    await tester.pumpAndSettle();
    expect(
      find.text('فيه توفير'),
      findsNothing,
      reason: 'the server has no such filter',
    );
    await tester.tap(find.byKey(const Key('store-filter-in-stock')));
    await tester.tap(find.text('الأقل سعرًا'));
    await tester.pump();
    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();
    expect(source.asked.last, (cheapest, 0));
    expect(find.byKey(const ValueKey('store-product-p52')), findsOneWidget);
    expect(
      find.text('2'),
      findsOneWidget,
      reason: 'two filters in use on the button',
    );
  });

  testWidgets('no result offers to clear, and a product opens its details', (
    tester,
  ) async {
    final nothing = opening.withText('zzz');
    final source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([_product(1)]);
    await pump(tester, source);

    await tester.tap(find.byKey(const ValueKey('store-product-p1')));
    await tester.pumpAndSettle();
    expect(
      find.byType(HomeOfferSheet),
      findsOneWidget,
      reason: 'bought at the partner: details, not a cart',
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('store-search')), 'zzz');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(source.asked.last, (nothing, 0));
    expect(find.text('لا توجد نتائج'), findsOneWidget);

    await tester.tap(find.text('مسح البحث والفلاتر'));
    await tester.pump();
    await tester.pump();
    expect(source.asked.last, (opening, 0));
    expect(find.byKey(const ValueKey('store-product-p1')), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('store-search')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('a first page that fails can be asked for again', (tester) async {
    final source = _Source()
      ..fail = true
      ..pages[(opening, 0)] = HomeOfferPage([_product(1)]);
    await pump(tester, source);
    expect(find.text('تعذر تحميل منتجات الشركاء'), findsOneWidget);

    source.fail = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('store-product-p1')), findsOneWidget);
  });
}
