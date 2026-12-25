import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_offer_sheet.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/widgets/show_store_button.dart';
import 'package:jovx_flutter_clean/features/store/domain/product_place_repository.dart';
import 'package:jovx_flutter_clean/features/store/presentation/product_details_screen.dart';
import 'package:jovx_flutter_clean/features/store/presentation/product_navigation.dart';
import 'package:jovx_flutter_clean/features/store/presentation/product_sheet_launcher.dart';

HomeOffer _offer({String storeId = 's1'}) => HomeOffer(
  id: 'p1',
  name: 'منتج باسم طويل جداً لا يتسع في السطر',
  storeName: 'متجر باسم طويل جداً لا يتسع في السطر',
  storeId: storeId,
  price: 125000000,
  memberPrice: 99000000,
  discountPercent: 21,
  points: 1000000,
);

class _Places implements ProductPlaceRepository {
  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

class _Directory implements PartnerDirectoryRepository {
  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async => const DirectoryPage([], total: 0);

  @override
  Future<List<StoreCategory>> categories() async => const [];

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

class _Observer extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushed.add(route);
}

void main() {
  setUpAll(() async {
    // The app font: the test font is far wider and would wrap any label.
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    await font.load();
  });

  void phone(WidgetTester t, [Size size = const Size(390, 844)]) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  Widget app(Widget child, {double textScale = 1, _Observer? observer}) =>
      MaterialApp(
        theme: JovxPremiumTheme.light,
        navigatorObservers: [?observer],
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Directionality(textDirection: TextDirection.rtl, child: page!),
        ),
        home: Scaffold(body: child),
      );

  Widget sheet({
    bool getIt = true,
    Future<bool> Function(BuildContext)? showStore,
    HomeOffer? offer,
    double textScale = 1,
  }) => app(
    SingleChildScrollView(
      child: HomeOfferSheet(
        offer: offer ?? _offer(),
        onGetIt: getIt ? (_) {} : null,
        onShowStore: showStore,
      ),
    ),
    textScale: textScale,
  );

  group('the sheet', () {
    testWidgets('has «احصل عليه» and «عرض المتجر» and no «إغلاق»', (t) async {
      phone(t);
      await t.pumpWidget(sheet(showStore: (_) async => true));
      expect(find.text('احصل عليه'), findsOneWidget);
      expect(find.text('عرض المتجر'), findsOneWidget);
      expect(find.text('إغلاق'), findsNothing);
      // The saving and the points keep their wording.
      expect(find.textContaining('توفّر'), findsOneWidget);
      expect(find.textContaining('وتكسب'), findsOneWidget);
    });

    testWidgets('without a store action it shows only «احصل عليه»', (t) async {
      phone(t);
      await t.pumpWidget(sheet());
      expect(find.text('احصل عليه'), findsOneWidget);
      expect(find.text('عرض المتجر'), findsNothing);
    });

    testWidgets('«احصل عليه» is the filled button and «عرض المتجر» the '
        'outlined one', (t) async {
      phone(t);
      await t.pumpWidget(sheet(showStore: (_) async => true));
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'احصل عليه'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'عرض المتجر'), findsOneWidget);
    });

    for (final setting in [
      (320.0, 1.0, true),
      (320.0, 1.3, true),
      (320.0, 2.0, false),
      (390.0, 1.0, true),
      (390.0, 2.0, false),
    ]) {
      testWidgets('at ${setting.$1} and text scale ${setting.$2} the buttons '
          '${setting.$3 ? 'sit side by side' : 'are stacked'}, never '
          'overflow and keep a 48 touch target', (t) async {
        phone(t, Size(setting.$1, 900));
        await t.pumpWidget(
          sheet(showStore: (_) async => true, textScale: setting.$2),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final getIt = t.getRect(find.byType(FilledButton));
        final store = t.getRect(find.byType(OutlinedButton));
        expect(getIt.height, greaterThanOrEqualTo(48));
        expect(store.height, greaterThanOrEqualTo(48));
        expect(getIt.width, greaterThanOrEqualTo(48));
        if (setting.$3) {
          expect((getIt.top - store.top).abs(), lessThan(1), reason: 'one row');
          // RTL: the primary button is at the start, the right.
          expect(getIt.left, greaterThan(store.left));
          expect(getIt.overlaps(store), isFalse);
          expect(getIt.size, store.size);
        } else {
          expect(store.top, greaterThanOrEqualTo(getIt.bottom));
        }
        // Everything stays inside the screen.
        expect(getIt.left, greaterThanOrEqualTo(0));
        expect(store.left, greaterThanOrEqualTo(0));
        expect(getIt.right, lessThanOrEqualTo(setting.$1));
        expect(store.right, lessThanOrEqualTo(setting.$1));
      });
    }

    group('the lines are the page\'s', () {
      HomeOffer offer({
        int price = 125000,
        int member = 99000,
        int discount = 21,
        int points = 1000,
        bool outOfStock = false,
      }) => HomeOffer(
        id: 'p1',
        name: 'منتج',
        storeName: 'متجر',
        storeId: 's1',
        price: price,
        memberPrice: member,
        discountPercent: discount,
        points: points,
        outOfStock: outOfStock,
      );

      Future<void> show(WidgetTester t, HomeOffer o) async {
        phone(t);
        await t.pumpWidget(sheet(offer: o));
      }

      testWidgets('an out-of-stock product shows the badge, and an available '
          'one does not', (t) async {
        await show(t, offer(outOfStock: true));
        expect(find.byKey(const Key('offer-sheet-out-of-stock')), findsOne);
        expect(find.text('غير متوفر حالياً'), findsOneWidget);
        expect(find.text('21%'), findsOneWidget, reason: 'beside the discount');
        await show(t, offer());
        await t.pump();
        expect(find.text('غير متوفر حالياً'), findsNothing);
      });

      testWidgets('a full offer shows the crossed price, the saving and the '
          'points', (t) async {
        await show(t, offer());
        expect(find.textContaining('توفّر'), findsOneWidget);
        expect(find.textContaining('تكسب'), findsOneWidget);
        expect(find.text('21%'), findsOneWidget);
        final crossed = find.byWidgetPredicate(
          (w) => w is Text && w.style?.decoration == TextDecoration.lineThrough,
        );
        expect(crossed, findsOneWidget);
      });

      testWidgets('no saving and no points: no line at all', (t) async {
        await show(
          t,
          offer(price: 99000, member: 99000, discount: 0, points: 0),
        );
        expect(find.textContaining('توفّر'), findsNothing);
        expect(find.textContaining('تكسب'), findsNothing);
      });

      testWidgets('the crossed price is hidden when it equals the member '
          'price', (t) async {
        await show(t, offer(price: 99000, member: 99000));
        final crossed = find.byWidgetPredicate(
          (w) => w is Text && w.style?.decoration == TextDecoration.lineThrough,
        );
        expect(crossed, findsNothing);
      });

      testWidgets('the discount badge is hidden at 0%', (t) async {
        await show(t, offer(discount: 0));
        expect(find.text('0%'), findsNothing);
      });

      testWidgets('points at 0 hide only the points', (t) async {
        await show(t, offer(points: 0));
        expect(find.textContaining('توفّر'), findsOneWidget);
        expect(find.textContaining('تكسب'), findsNothing);
      });
    });

    testWidgets('a tap on «احصل عليه» runs its action once', (t) async {
      phone(t);
      var taps = 0;
      await t.pumpWidget(
        app(HomeOfferSheet(offer: _offer(), onGetIt: (_) => taps++)),
      );
      await t.tap(find.text('احصل عليه'));
      expect(taps, 1);
    });

    testWidgets('«عرض المتجر» shows progress and cannot be tapped twice', (
      t,
    ) async {
      phone(t);
      final answer = Completer<bool>();
      var opened = 0;
      await t.pumpWidget(
        sheet(
          showStore: (_) {
            opened++;
            return answer.future;
          },
        ),
      );
      expect(find.byKey(ShowStoreButton.progressKey), findsNothing);

      await t.tap(find.text('عرض المتجر'));
      await t.pump();
      expect(find.byKey(ShowStoreButton.progressKey), findsOneWidget);
      final button = t.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(button.onPressed, isNull);
      await t.tap(find.text('عرض المتجر'), warnIfMissed: false);
      await t.pump();
      expect(opened, 1);

      answer.complete(true);
      await t.pump();
      expect(find.byKey(ShowStoreButton.progressKey), findsNothing);
    });

    testWidgets('when nothing opens a snack says so and the button is ready '
        'again', (t) async {
      phone(t);
      var opened = 0;
      await t.pumpWidget(
        sheet(
          showStore: (_) async {
            opened++;
            return false;
          },
        ),
      );
      await t.tap(find.text('عرض المتجر'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(
        find.text('تعذر فتح صفحة المتجر. تحقق من الاتصال ثم أعد المحاولة.'),
        findsOneWidget,
      );
      expect(find.byKey(ShowStoreButton.progressKey), findsNothing);
      final button = t.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(button.onPressed, isNotNull);

      await t.tap(find.text('عرض المتجر'));
      await t.pump();
      expect(opened, 2);
      // Let the snack leave before the test ends.
      await t.pump(const Duration(seconds: 4));
    });

    testWidgets('an opening that throws is a failure, not a crash', (t) async {
      phone(t);
      await t.pumpWidget(
        sheet(showStore: (_) async => throw StateError('offline')),
      );
      await t.tap(find.text('عرض المتجر'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      expect(find.textContaining('تعذر فتح صفحة المتجر'), findsOneWidget);
      await t.pump(const Duration(seconds: 4));
    });
  });

  group('the launchers', () {
    late JovxController controller;
    late _Observer observer;

    Future<void> open(
      WidgetTester t,
      Future<void> Function(BuildContext context) show,
    ) async {
      phone(t);
      controller = JovxController();
      addTearDown(controller.dispose);
      observer = _Observer();
      await t.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => show(context),
              child: const Text('open'),
            ),
          ),
          observer: observer,
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    testWidgets('a product with a store gets both buttons', (t) async {
      await open(
        t,
        (context) => showProductSheet(
          context,
          _offer(),
          controller: controller,
          directory: _Directory(),
          places: _Places(),
        ),
      );
      expect(find.byType(HomeOfferSheet), findsOneWidget);
      expect(find.text('احصل عليه'), findsOneWidget);
      expect(find.text('عرض المتجر'), findsOneWidget);
    });

    testWidgets('a product without a store id has no «عرض المتجر»', (t) async {
      await open(
        t,
        (context) => showProductSheet(
          context,
          _offer(storeId: ''),
          controller: controller,
          directory: _Directory(),
          places: _Places(),
        ),
      );
      expect(find.text('احصل عليه'), findsOneWidget);
      expect(find.text('عرض المتجر'), findsNothing);
    });

    testWidgets('inside its own store the sheet has only «احصل عليه»', (
      t,
    ) async {
      await open(
        t,
        (context) => showProductSheetInStore(
          context,
          _offer(),
          controller: controller,
          places: _Places(),
        ),
      );
      expect(find.text('احصل عليه'), findsOneWidget);
      expect(find.text('عرض المتجر'), findsNothing);
    });

    testWidgets('«احصل عليه» replaces the sheet with the product page, '
        'with the member position and «عرض المتجر»', (t) async {
      await open(t, (context) {
        controller
          ..userLatitude = 33.5
          ..userLongitude = 36.3;
        return showProductSheet(
          context,
          _offer(),
          controller: controller,
          directory: _Directory(),
          places: _Places(),
        );
      });
      await t.tap(find.text('احصل عليه'));
      await t.pumpAndSettle();
      expect(find.byType(HomeOfferSheet), findsNothing);
      final page = t.widget<ProductDetailsScreen>(
        find.byType(ProductDetailsScreen),
      );
      expect(page.offer.id, 'p1');
      expect(page.userLatitude, 33.5);
      expect(page.userLongitude, 36.3);
      expect(page.onShowStore, isNotNull);
    });

    testWidgets('the page opened inside a store has no «عرض المتجر»', (
      t,
    ) async {
      await open(
        t,
        (context) => showProductSheetInStore(
          context,
          _offer(),
          controller: controller,
          places: _Places(),
        ),
      );
      await t.tap(find.text('احصل عليه'));
      await t.pumpAndSettle();
      expect(find.byType(ProductDetailsScreen), findsOneWidget);
      expect(find.text('عرض المتجر'), findsNothing);
    });

    testWidgets('«عرض المتجر» closes the sheet and opens the partner page '
        'on its store tab', (t) async {
      await open(t, (context) {
        controller.catalog = const PublicCatalog(
          partners: [
            PartnerSummary(
              id: 'p1',
              slug: 'p1',
              name: 'ناصيف',
              category: '',
              discount: 0,
              imageUrl: '',
              description: '',
              location: '',
              featured: false,
              branches: [
                PartnerBranch(
                  id: 's1',
                  name: 'فرع',
                  city: '',
                  address: '',
                  latitude: null,
                  longitude: null,
                ),
              ],
            ),
          ],
          membershipPrice: 0,
        );
        controller
          ..userLatitude = 33.5
          ..userLongitude = 36.3;
        return showProductSheet(
          context,
          _offer(),
          controller: controller,
          directory: _Directory(),
          places: _Places(),
        );
      });
      await t.tap(find.text('عرض المتجر'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(HomeOfferSheet), findsNothing);
      final page = t.widget<PartnerDetailsScreen>(
        find.byType(PartnerDetailsScreen),
      );
      expect(page.partner.id, 'p1');
      expect(page.initialTab, PartnerPageTab.store);
      expect(page.userLatitude, 33.5);
      // One store is not all the partner's stores: the page looks them up.
      expect(page.springStores, isNull);
    });
  });
}
