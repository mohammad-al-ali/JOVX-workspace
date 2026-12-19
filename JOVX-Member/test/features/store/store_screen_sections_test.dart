import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_offer_sheet.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart'
    show PartnerTier;
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_sections.dart';
import 'package:jovx_flutter_clean/features/store/presentation/jovx_product_card.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_modern_widgets.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_partner_destination.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_products_controller.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _GuestController extends JovxController {
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

class _MemberController extends _GuestController {
  @override
  bool get loggedIn => true;
}

HomeOffer _product(String id, {bool favorite = false}) => HomeOffer(
  id: id,
  name: 'منتج $id',
  storeName: 'متجر',
  categoryId: 'c1',
  categoryName: 'وجبات',
  price: 1000,
  memberPrice: 900,
  discountPercent: 10,
  points: 80,
  favorite: favorite,
);

StoreSection _section(
  String partner, {
  PartnerTier? tier,
  int shown = 2,
  int? count,
  String? name,
}) => StoreSection(
  partnerId: partner,
  partnerName: name ?? 'شريك $partner',
  tier: tier,
  storeIds: ['store-$partner-1', 'store-$partner-2'],
  productCount: count ?? shown,
  products: [for (var i = 1; i <= shown; i++) _product('$partner-$i')],
);

class _Source
    implements StoreProductsSource, StoreSectionsSource, StoreFavoritesSource {
  final flat = <(StoreQuery, int)>[];
  final sectionAsks = <(String, int)>[];
  final pages = <(StoreQuery, int), HomeOfferPage>{};
  final sectionPages = <(String, int), StoreSectionPage>{};
  final holds = <(String, int), Completer<void>>{};
  final marked = <(String, bool)>[];
  bool noRoute = false;
  bool offline = false;
  final failOnce = <int>{};

  @override
  Future<HomeOfferPage> products(
    StoreQuery query, {
    int offset = 0,
    int? seed,
  }) async {
    flat.add((query, offset));
    return pages[(query, offset)] ?? const HomeOfferPage([]);
  }

  @override
  Future<StoreSectionPage> sections(String categoryId, {int offset = 0}) async {
    sectionAsks.add((categoryId, offset));
    final wait = holds.remove((categoryId, offset));
    if (wait != null) await wait.future;
    if (noRoute) throw const StoreSectionsUnsupported();
    if (offline || failOnce.remove(offset)) throw StateError('offline');
    return sectionPages[(categoryId, offset)] ?? const StoreSectionPage([]);
  }

  @override
  Future<List<StoreCategory>> categories() async => const [
    StoreCategory(id: 'c1', name: 'وجبات'),
    StoreCategory(id: 'c2', name: 'ملابس'),
  ];

  @override
  Future<void> setFavorite(String productId, {required bool favorite}) async {
    marked.add((productId, favorite));
  }
}

const _storeTab = 2;

void main() {
  const opening = StoreQuery();
  final meals = opening.withCategory('c1');

  late _Source source;
  late ValueNotifier<int> tab;
  late DateTime now;
  final opened = <StoreSection>[];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    await font.load();
  });

  setUp(() {
    now = DateTime(2026, 12, 15, 12);
    tab = ValueNotifier<int>(_storeTab);
    opened.clear();
    source = _Source()
      ..pages[(opening, 0)] = HomeOfferPage([_product('a1')], total: 1)
      ..pages[(meals.withText('قهوة'), 0)] = HomeOfferPage([_product('f1')])
      ..sectionPages[('c1', 0)] = StoreSectionPage([
        _section('g', tier: PartnerTier.gold, shown: 6, count: 14),
        _section('s', tier: PartnerTier.silver, shown: 3),
        _section('r', shown: 2),
      ], total: 3);
  });
  tearDown(() => tab.dispose());

  Future<StoreProductsController> pump(
    WidgetTester tester, {
    bool member = false,
    double width = 375,
    double height = 3600,
    double textScale = 1,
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
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = member ? _MemberController() : _GuestController();
    addTearDown(controller.dispose);
    final store = StoreProductsController(
      source: source,
      clock: () => now,
      randomSeed: () => 1,
    );
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: StoreScreen(
              controller: controller,
              products: store,
              activeTab: tab,
              tabIndex: _storeTab,
              openPartner: (_, section) => opened.add(section),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return store;
  }

  Future<void> chooseMeals(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('store-category-c1')));
    await tester.pump();
    await tester.pump();
  }

  Finder card(String id) => find.byKey(ValueKey('store-product-$id'));
  Finder heading(String partner) =>
      find.byKey(ValueKey('store-section-$partner'));
  Finder toggle(String partner) =>
      find.byKey(ValueKey('store-section-toggle-$partner'));
  Finder viewAll(String partner) =>
      find.byKey(ValueKey('store-section-all-$partner'));

  double arrowTurns(WidgetTester tester, String partner) => tester
      .widget<AnimatedRotation>(
        find.byKey(ValueKey('store-section-arrow-$partner')),
      )
      .turns;

  testWidgets('a category shows one heading per partner, in the server '
      'order, all open', (tester) async {
    await pump(tester);
    await chooseMeals(tester);

    expect(source.sectionAsks, [('c1', 0)]);
    expect(source.flat, [(opening, 0)]);
    final tops = [
      for (final partner in ['g', 's', 'r'])
        tester.getTopLeft(find.text('شريك $partner')).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    for (final partner in ['g', 's', 'r']) {
      expect(heading(partner), findsOneWidget);
      expect(arrowTurns(tester, partner), 0.5, reason: 'open');
    }
    expect(find.byType(JovxStoreSkeletonGrid), findsNothing);
  });

  testWidgets('the heading says how many products the partner has, and its '
      'tier shows as a mark; a regular partner has none', (tester) async {
    await pump(tester);
    await chooseMeals(tester);

    expect(find.text('14 منتجًا'), findsOneWidget);
    expect(find.text('3 منتجات'), findsOneWidget);
    expect(find.text('منتجان'), findsOneWidget);
    Finder marks(String partner) => find.descendant(
      of: heading(partner),
      matching: find.byIcon(Icons.workspace_premium_rounded),
    );
    expect(marks('g'), findsOneWidget);
    expect(marks('s'), findsOneWidget);
    expect(marks('r'), findsNothing);
    expect(
      find.descendant(
        of: heading('r'),
        matching: find.byIcon(Icons.storefront_outlined),
      ),
      findsNothing,
    );
    Color markColor(String partner) =>
        tester.widget<Icon>(marks(partner)).color!;
    expect(markColor('g'), isNot(markColor('s')), reason: 'metal colours');
  });

  testWidgets('a section holds its products as the flat list shows them: '
      'the same card in the same grid', (tester) async {
    await pump(tester);
    await chooseMeals(tester);

    for (var i = 1; i <= 6; i++) {
      expect(card('g-$i'), findsOneWidget, reason: 'six cards');
    }
    expect(card('g-7'), findsNothing);
    expect(tester.widget(card('g-1')), isA<JovxStoreProductCard>());
    expect(
      find.descendant(of: card('g-1'), matching: find.byType(JovxProductCard)),
      findsOneWidget,
    );
    expect(find.byType(SliverGrid), findsNWidgets(3));
    // Two columns, as the flat list: g-1 and g-2 are on one row.
    expect(
      tester.getTopLeft(card('g-1')).dy,
      tester.getTopLeft(card('g-2')).dy,
    );
    expect(
      tester.getTopLeft(card('g-3')).dy,
      greaterThan(tester.getTopLeft(card('g-1')).dy),
    );
  });

  testWidgets('«عرض الكل» shows only for a partner with more products than '
      'the six sent, and opens that partner with its arguments', (
    tester,
  ) async {
    await pump(tester);
    await chooseMeals(tester);

    expect(viewAll('g'), findsOneWidget);
    expect(viewAll('s'), findsNothing);
    expect(viewAll('r'), findsNothing);
    expect(find.text('عرض الكل'), findsOneWidget);

    await tester.ensureVisible(viewAll('g'));
    await tester.tap(viewAll('g'));
    await tester.pump();

    expect(opened.length, 1);
    expect(opened.single.partnerId, 'g');
    expect(opened.single.partnerName, 'شريك g');
    expect(opened.single.storeIds, ['store-g-1', 'store-g-2']);
    expect(opened.single.tier, PartnerTier.gold);
    expect(find.byType(HomeOfferSheet), findsNothing);
  });

  testWidgets('«عرض الكل» is a 48 high button and hides with its section', (
    tester,
  ) async {
    await pump(tester);
    await chooseMeals(tester);
    expect(tester.getSize(viewAll('g')).height, greaterThanOrEqualTo(48));

    await tester.tap(toggle('g'));
    await tester.pump();
    expect(viewAll('g'), findsNothing);
    await tester.tap(toggle('g'));
    await tester.pump();
    expect(viewAll('g'), findsOneWidget);
  });

  testWidgets('the heading folds and opens only its own cards, the arrow '
      'turns half a round and the others stay', (tester) async {
    await pump(tester);
    await chooseMeals(tester);
    expect(tester.getSize(toggle('g')).height, greaterThanOrEqualTo(48));

    await tester.tap(toggle('g'));
    await tester.pump();

    expect(card('g-1'), findsNothing);
    expect(card('s-1'), findsOneWidget);
    expect(card('r-1'), findsOneWidget);
    expect(find.text('شريك g'), findsOneWidget, reason: 'the heading stays');
    expect(arrowTurns(tester, 'g'), 0);
    expect(arrowTurns(tester, 's'), 0.5);
    expect(find.byType(SliverGrid), findsNWidgets(2));

    await tester.tap(toggle('g'));
    await tester.pump();
    expect(card('g-1'), findsOneWidget);
    expect(arrowTurns(tester, 'g'), 0.5);
  });

  testWidgets('the arrow is the tier headings one: the same chevron, at the '
      'end of the row in right-to-left', (tester) async {
    await pump(tester);
    await chooseMeals(tester);

    final icon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const ValueKey('store-section-arrow-g')),
        matching: find.byType(Icon),
      ),
    );
    expect(icon.icon, Icons.expand_more_rounded);
    expect(
      tester.getCenter(find.byKey(const ValueKey('store-section-arrow-g'))).dx,
      lessThan(tester.getCenter(find.text('شريك g')).dx),
    );
  });

  testWidgets('a screen reader hears the partner, its tier and count, '
      'whether it is open, and how to fold it', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    await chooseMeals(tester);

    var data = tester.getSemantics(heading('g'));
    expect(data.label, 'شريك g، شريك ذهبي، 14 منتجًا');
    expect(data.value, 'مفتوح');
    expect(data.hint, 'اضغط لطي القسم');
    expect(data.flagsCollection.isExpanded, ui.Tristate.isTrue);
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isHeader, isTrue);

    data = tester.getSemantics(heading('r'));
    expect(data.label, 'شريك r، منتجان', reason: 'a regular partner: no tier');

    await tester.tap(heading('g'));
    await tester.pump();
    data = tester.getSemantics(heading('g'));
    expect(data.value, 'مطوي');
    expect(data.hint, 'اضغط لفتح القسم');
    expect(data.flagsCollection.isExpanded, ui.Tristate.isFalse);
    semantics.dispose();
  });

  testWidgets('a tap on a card opens the product as in the flat list, and '
      'changes nothing behind it', (tester) async {
    await pump(tester);
    await chooseMeals(tester);
    await tester.tap(toggle('s'));
    await tester.pump();
    final asked = source.sectionAsks.length;

    await tester.tap(card('g-1'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeOfferSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(HomeOfferSheet))).pop();
    await tester.pumpAndSettle();

    expect(find.byType(HomeOfferSheet), findsNothing);
    expect(card('s-1'), findsNothing, reason: 'still folded');
    expect(card('g-1'), findsOneWidget);
    expect(source.sectionAsks.length, asked);
    expect(find.byType(SliverGrid), findsNWidgets(2));
  });

  testWidgets('a heart inside a section works as in the flat list', (
    tester,
  ) async {
    await pump(tester, member: true);
    await chooseMeals(tester);
    final heart = find.descendant(
      of: card('g-1'),
      matching: find.byKey(const Key('product-card-favorite')),
    );
    JovxProductCard cardOf(String id) => tester.widget<JovxProductCard>(
      find.descendant(of: card(id), matching: find.byType(JovxProductCard)),
    );
    expect(cardOf('g-1').favorite, isFalse);

    await tester.tap(heart);
    await tester.pump();
    await tester.pump();

    expect(source.marked, [('g-1', true)]);
    expect(cardOf('g-1').favorite, isTrue);
    expect(cardOf('g-2').favorite, isFalse);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a guest who taps a heart in a section is asked to sign in', (
    tester,
  ) async {
    await pump(tester);
    await chooseMeals(tester);

    await tester.tap(
      find.descendant(
        of: card('g-1'),
        matching: find.byKey(const Key('product-card-favorite')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
    expect(source.marked, isEmpty);
  });

  group('with something else narrowing the category', () {
    testWidgets('a search shows the flat list, and clearing it the sections', (
      tester,
    ) async {
      await pump(tester);
      await chooseMeals(tester);

      await tester.enterText(find.byKey(const Key('store-search')), 'قهوة');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(card('f1'), findsOneWidget);
      expect(heading('g'), findsNothing);
      expect(source.flat.last, (meals.withText('قهوة'), 0));

      await tester.enterText(find.byKey(const Key('store-search')), '');
      await tester.pump();
      await tester.pump();
      expect(heading('g'), findsOneWidget);
      expect(card('f1'), findsNothing);
    });

    testWidgets('a chosen order shows the flat list', (tester) async {
      final cheapest = meals.withFilters(
        inStockOnly: false,
        order: StoreOrder.highestPoints,
      );
      source.pages[(cheapest, 0)] = HomeOfferPage([_product('f2')]);
      await pump(tester);
      await chooseMeals(tester);

      await tester.tap(find.byKey(const Key('store-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الأعلى نقاطاً'));
      await tester.pump();
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();

      expect(card('f2'), findsOneWidget);
      expect(heading('g'), findsNothing);
      expect(source.flat.last, (cheapest, 0));
    });

    testWidgets('the stock filter shows the flat list', (tester) async {
      final inStock = meals.withFilters(
        inStockOnly: true,
        order: StoreOrder.recommended,
      );
      source.pages[(inStock, 0)] = HomeOfferPage([_product('f3')]);
      await pump(tester);
      await chooseMeals(tester);

      await tester.tap(find.byKey(const Key('store-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('store-filter-in-stock')));
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();

      expect(card('f3'), findsOneWidget);
      expect(heading('g'), findsNothing);
    });

    testWidgets('favourites only shows the flat list', (tester) async {
      final mine = meals.withFavoritesOnly(true);
      source.pages[(mine, 0)] = HomeOfferPage([_product('f4', favorite: true)]);
      await pump(tester, member: true);
      await chooseMeals(tester);

      await tester.tap(find.byKey(const Key('store-favorites')));
      await tester.pump();
      await tester.pump();

      expect(card('f4'), findsOneWidget);
      expect(heading('g'), findsNothing);
      expect(source.flat.last, (mine, 0));
    });
  });

  group('states', () {
    testWidgets('the first page loading shows the page skeleton', (
      tester,
    ) async {
      final late = source.holds[('c1', 0)] = Completer<void>();
      await pump(tester);
      await chooseMeals(tester);

      expect(find.byType(JovxStoreSkeletonGrid), findsOneWidget);
      expect(heading('g'), findsNothing);

      late.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(JovxStoreSkeletonGrid), findsNothing);
      expect(heading('g'), findsOneWidget);
    });

    testWidgets('an empty category says so, with the way out', (tester) async {
      source.sectionPages.remove(('c1', 0));
      await pump(tester);
      await chooseMeals(tester);

      expect(find.text('لا توجد نتائج'), findsOneWidget);
      expect(find.text('مسح البحث والفلاتر'), findsOneWidget);
      expect(find.byType(JovxStoreSkeletonGrid), findsNothing);

      await tester.tap(find.text('مسح البحث والفلاتر'));
      await tester.pump();
      await tester.pump();
      expect(card('a1'), findsOneWidget, reason: 'the opening list again');
    });

    testWidgets('a failing first page says so and retries', (tester) async {
      source.offline = true;
      await pump(tester);
      await chooseMeals(tester);

      expect(find.text('تعذر تحميل منتجات الشركاء'), findsOneWidget);
      expect(heading('g'), findsNothing);

      source.offline = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump();
      await tester.pump();
      expect(heading('g'), findsOneWidget);
      expect(find.text('تعذر تحميل منتجات الشركاء'), findsNothing);
    });

    testWidgets('the next page is asked near the end with the offset the '
        'server named, with a loading row meanwhile', (tester) async {
      source.sectionPages[('c1', 0)] = StoreSectionPage(
        [for (var i = 0; i < 4; i++) _section('p$i', shown: 6, count: 6)],
        nextOffset: 4,
        total: 6,
      );
      source.sectionPages[('c1', 4)] = StoreSectionPage([
        _section('q1'),
        _section('q2'),
      ], total: 6);
      final late = source.holds[('c1', 4)] = Completer<void>();
      await pump(tester, height: 812);
      await chooseMeals(tester);
      expect(source.sectionAsks, [('c1', 0)], reason: 'not yet near the end');

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
      await tester.pump();
      await tester.pump();

      expect(source.sectionAsks.last, ('c1', 4));
      expect(find.byKey(const Key('store-more-loading')), findsOneWidget);

      late.complete();
      await tester.pump();
      await tester.pump();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
      await tester.pump();
      expect(find.byKey(const Key('store-more-loading')), findsNothing);
      expect(heading('q2'), findsOneWidget);
      expect(source.sectionAsks.length, 2, reason: 'asked once, not again');
    });

    testWidgets('a later page that fails shows the retry row, which asks '
        'the same offset again', (tester) async {
      source.sectionPages[('c1', 0)] = StoreSectionPage(
        [for (var i = 0; i < 4; i++) _section('p$i', shown: 6, count: 6)],
        nextOffset: 4,
        total: 5,
      );
      source.sectionPages[('c1', 4)] = StoreSectionPage([
        _section('q1'),
      ], total: 5);
      source.failOnce.add(4);
      await pump(tester, height: 812);
      await chooseMeals(tester);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
      await tester.pump();
      await tester.pump();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -6000));
      await tester.pump();

      expect(find.byKey(const Key('store-more-retry')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('store-more-retry')));
      await tester.tap(find.byKey(const Key('store-more-retry')));
      await tester.pump();
      await tester.pump();
      expect(source.sectionAsks.last, ('c1', 4));
      expect(find.byKey(const Key('store-more-retry')), findsNothing);
    });

    testWidgets('a server without the route shows the flat list of the '
        'category', (tester) async {
      source.noRoute = true;
      source.pages[(meals, 0)] = HomeOfferPage([_product('m1')]);
      await pump(tester);
      await chooseMeals(tester);

      expect(card('m1'), findsOneWidget);
      expect(heading('g'), findsNothing);
      expect(find.text('تعذر تحميل منتجات الشركاء'), findsNothing);
    });
  });

  group('a pull to refresh', () {
    testWidgets('keeps the sections on screen until the new first page '
        'arrives, and again when it fails', (tester) async {
      await pump(tester, height: 812);
      await chooseMeals(tester);
      source.sectionPages[('c1', 0)] = StoreSectionPage([
        _section('n', shown: 1),
      ], total: 1);
      final late = source.holds[('c1', 0)] = Completer<void>();

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(source.sectionAsks.last, ('c1', 0));
      expect(heading('g'), findsOneWidget, reason: 'what was shown stays');
      expect(card('g-1'), findsOneWidget);
      expect(find.byType(JovxStoreSkeletonGrid), findsNothing);
      expect(find.byKey(const Key('store-more-loading')), findsNothing);

      late.complete();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(heading('n'), findsOneWidget);
      expect(heading('g'), findsNothing);

      source.offline = true;
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(
        heading('n'),
        findsOneWidget,
        reason: 'a failed refresh leaves it',
      );
      expect(find.text('تعذر تحميل منتجات الشركاء'), findsNothing);
    });

    testWidgets('keeps the flat list cards on screen too', (tester) async {
      source.pages[(opening, 0)] = HomeOfferPage([_product('a1')], total: 1);
      await pump(tester, height: 812);
      expect(card('a1'), findsOneWidget);
      source.pages[(opening, 0)] = HomeOfferPage([_product('a2')], total: 1);
      final before = source.flat.length;

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(source.flat.length, before + 1);
      await tester.pump(const Duration(seconds: 2));
      expect(card('a2'), findsOneWidget);
      expect(card('a1'), findsNothing);
    });
  });

  group('sections that cannot be shown', () {
    testWidgets('a page of them does not stall the paging: the page asks '
        'on by itself and shows what comes next', (tester) async {
      source.sectionPages[('c1', 0)] = const StoreSectionPage(
        [],
        nextOffset: 10,
        total: 11,
      );
      source.sectionPages[('c1', 10)] = StoreSectionPage([
        _section('g', shown: 2),
      ], total: 11);
      await pump(tester);
      await chooseMeals(tester);
      await tester.pump();
      await tester.pump();

      expect(source.sectionAsks, [('c1', 0), ('c1', 10)]);
      expect(heading('g'), findsOneWidget);
      expect(find.text('لا توجد نتائج'), findsNothing);
    });

    testWidgets('a server that repeats its next offset does not make the '
        'page ask for ever', (tester) async {
      source.sectionPages[('c1', 0)] = const StoreSectionPage(
        [],
        nextOffset: 0,
        total: 11,
      );
      await pump(tester);
      await chooseMeals(tester);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(source.sectionAsks, [('c1', 0)]);
      expect(find.text('لا توجد نتائج'), findsOneWidget);
    });
  });

  group('leaving the tab', () {
    testWidgets('goes back to the original state; the category again is '
        'open', (tester) async {
      await pump(tester);
      await chooseMeals(tester);
      await tester.tap(toggle('g'));
      await tester.pump();

      tab.value = 0;
      await tester.pump();
      expect(heading('g'), findsNothing);
      expect(card('a1'), findsOneWidget);
      now = now.add(const Duration(seconds: 2));
      tab.value = _storeTab;
      await tester.pump();
      await tester.pump();

      await chooseMeals(tester);
      expect(card('g-1'), findsOneWidget, reason: 'folding was forgotten');
      expect(arrowTurns(tester, 'g'), 0.5);
    });
  });

  group('small screens', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('320 px wide, text ${scale}x, right to left: no overflow, '
          'a long name and a long count fit', (tester) async {
        source.sectionPages[('c1', 0)] = StoreSectionPage([
          _section(
            'g',
            tier: PartnerTier.gold,
            shown: 6,
            count: 12345,
            name: 'مجموعة المطاعم والمقاهي الراقية للوجبات السريعة والحلويات',
          ),
          _section('s', tier: PartnerTier.silver, shown: 3, count: 9),
          _section('r', shown: 1),
        ], total: 3);
        await pump(tester, width: 320, height: 812, textScale: scale);
        await chooseMeals(tester);
        final scrollable = find.byType(Scrollable).first;

        await tester.scrollUntilVisible(
          heading('g'),
          300,
          scrollable: scrollable,
        );
        expect(tester.getSize(heading('g')).width, lessThanOrEqualTo(320));
        expect(tester.getSize(toggle('g')).height, greaterThanOrEqualTo(48));
        await tester.scrollUntilVisible(
          viewAll('g'),
          300,
          scrollable: scrollable,
        );
        expect(tester.getSize(viewAll('g')).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(viewAll('g')).width, lessThanOrEqualTo(320));
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          heading('r'),
          300,
          scrollable: scrollable,
        );
        await tester.scrollUntilVisible(
          card('r-1'),
          300,
          scrollable: scrollable,
        );

        // Folded: the heading alone.
        await tester.scrollUntilVisible(
          heading('g'),
          -300,
          scrollable: scrollable,
        );
        await tester.tap(toggle('g'));
        await tester.pump();
        expect(card('g-1'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the partner a section opens', () {
    final section = _section('g', tier: PartnerTier.silver, shown: 2, count: 9);

    test("is given the section's partner id, name, tier and stores", () {
      final controller = _GuestController()
        ..userLatitude = 33.5
        ..userLongitude = 36.3;
      addTearDown(controller.dispose);

      final page = storePartnerPage(controller, section);

      expect(page.springPartnerId, 'g');
      expect(page.tier, PartnerTier.silver);
      expect(page.partner.name, 'شريك g');
      expect(page.partner.branches.map((b) => b.id), [
        'store-g-1',
        'store-g-2',
      ], reason: "what the page matches the directory's stores by");
      expect(page.springStores, isNull, reason: 'the page looks them up');
      expect(page.userLatitude, 33.5);
      expect(page.userLongitude, 36.3);
      expect(page.controller, controller);
      expect(page.initialTab, PartnerPageTab.store);
    });

    test("uses the old catalog's partner when one owns a store", () {
      const legacy = PartnerSummary(
        id: 'legacy-1',
        slug: 'x',
        name: 'الاسم القديم',
        category: 'مطاعم',
        discount: 10,
        imageUrl: 'https://example.test/logo.png',
        description: 'وصف',
        location: '',
        featured: false,
        branches: [
          PartnerBranch(
            id: 'store-g-2',
            name: 'فرع',
            city: '',
            address: '',
            latitude: null,
            longitude: null,
          ),
        ],
      );
      final controller = _GuestController()
        ..catalog = const PublicCatalog(partners: [legacy], membershipPrice: 0);
      addTearDown(controller.dispose);

      final page = storePartnerPage(controller, section);

      expect(page.partner.id, 'legacy-1');
      expect(page.springPartnerId, 'g');
    });

    testWidgets('opens as a page on top', (tester) async {
      final controller = _GuestController();
      addTearDown(controller.dispose);
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );

      openStorePartner(context, controller, section);

      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final page = tester.widget<PartnerDetailsScreen>(
        find.byType(PartnerDetailsScreen),
      );
      expect(page.springPartnerId, 'g');
      expect(page.partner.name, 'شريك g');
    });
  });
}
