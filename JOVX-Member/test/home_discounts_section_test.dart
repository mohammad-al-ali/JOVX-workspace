import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/home/presentation/home_snap_strip.dart';
import 'package:jovx_flutter_clean/features/store/presentation/jovx_product_card.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/home/data/home_discounts_repository.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_discount_card.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_discounts_controller.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_discounts_screen.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_discounts_section.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_offer_sheet.dart';

JovxController _appController() => JovxController();

HomeOffer _offer(
  String id,
  int percent, {
  String category = 'c1',
  bool featured = false,
}) => HomeOffer(
  id: id,
  name: 'منتج $id',
  storeName: 'متجر $id',
  categoryId: category,
  categoryName: category == 'c1' ? 'وجبات' : 'ملابس',
  price: 1000,
  memberPrice: 1000 - percent * 10,
  discountPercent: percent,
  points: 20,
  featured: featured,
);

class _Repository extends HomeDiscountsRepository {
  List<HomeOffer> topOffers = [];
  bool fail = false;
  final asked = <(String?, int)>[];
  Map<(String?, int), HomeOfferPage> pages = {};

  @override
  Future<List<HomeOffer>> top() async {
    if (fail) throw StateError('offline');
    return topOffers;
  }

  @override
  Future<HomeOfferPage> all({String? categoryId, int offset = 0}) async {
    asked.add((categoryId, offset));
    if (fail) throw StateError('offline');
    return pages[(categoryId, offset)] ?? const HomeOfferPage([]);
  }
}

class _Server implements HttpClientAdapter {
  _Server(this.body);
  final Object Function(RequestOptions) body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body(options)),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements spring.TokenStore {
  @override
  Future<spring.AuthTokens?> read() async => null;
  @override
  Future<void> write(spring.AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

Map<String, Object?> _item(String id, int percent) => {
  'id': id,
  'productId': id,
  'name': 'منتج $id',
  'storeName': 'متجر',
  'categoryId': 'c1',
  'categoryName': 'وجبات',
  'priceAmount': 1000,
  'memberPriceAmount': 1000 - percent * 10,
  'discountPercent': percent,
  'points': 5,
  'imageUrls': <String>[],
};

(HomeDiscountsRepository, _Server) _api(Object Function(RequestOptions) body) {
  final server = _Server(body);
  final dio = spring.createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
    ..httpClientAdapter = server;
  return (HomeDiscountsRepository(api: spring.JovxApi(dio)), server);
}

Widget _app(
  Widget child, {
  double textScale = 1,
  TextDirection direction = TextDirection.rtl,
}) => MaterialApp(
  theme: JovxPremiumTheme.light,
  builder: (context, page) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: Directionality(textDirection: direction, child: page!),
  ),
  home: Scaffold(
    body: SingleChildScrollView(
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    ),
  ),
);

void main() {
  setUpAll(() async {
    // The app font: the test font is far wider and would wrap any title.
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    await font.load();
  });

  void phone(WidgetTester t, [Size size = const Size(375, 812)]) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  group('repository', () {
    test('keeps the server order of the Home list', () async {
      final (repository, server) = _api(
        (_) => {
          'items': [_item('b', 10), _item('a', 40), _item('c', 25)],
        },
      );
      final offers = await repository.top();
      expect(offers.map((o) => o.id), ['b', 'a', 'c']);
      expect(offers.first.saving, 100);
      expect(server.requests.single.path, '/api/v1/public/home/top-discounts');
      expect(server.requests.single.queryParameters, {'limit': 8});
    });

    test('the Home list keeps the store id and every picture', () async {
      final (repository, _) = _api(
        (_) => {
          'items': [
            {
              ..._item('a', 10),
              'storeId': 's1',
              'imageUrls': ['https://cdn/1.png', 'https://cdn/2.png'],
            },
            _item('b', 20),
          ],
        },
      );
      final offers = await repository.top();
      expect(offers.first.storeId, 's1');
      expect(offers.first.imageUrl, 'https://cdn/1.png');
      expect(offers.first.imageUrls, [
        'https://cdn/1.png',
        'https://cdn/2.png',
      ]);
      // The Home route sends no city: the field stays empty.
      expect(offers.first.cityName, isEmpty);
      expect(offers.last.storeId, isEmpty);
      expect(offers.last.imageUrls, isEmpty);
    });

    test(
      'the full list keeps the store id, the city and every picture',
      () async {
        final (repository, _) = _api(
          (_) => {
            'total': 1,
            'items': [
              {
                ..._item('a', 20),
                'storeId': 's9',
                'cityName': 'دمشق',
                'imageUrls': ['https://cdn/1.png', 'https://cdn/2.png'],
              },
            ],
          },
        );
        final offer = (await repository.all()).offers.single;
        expect(offer.storeId, 's9');
        expect(offer.cityName, 'دمشق');
        expect(offer.imageUrls, ['https://cdn/1.png', 'https://cdn/2.png']);
      },
    );

    test('asks for discounts in percent order and stops at none', () async {
      final (repository, server) = _api(
        (_) => {
          'total': 90,
          'items': [_item('a', 20), _item('b', 0)],
        },
      );
      final page = await repository.all(categoryId: 'c1');
      expect(page.offers.map((o) => o.id), ['a']);
      expect(page.nextOffset, isNull);
      expect(
        server.requests.single.queryParameters,
        containsPair('sort', 'DISCOUNT_PERCENT_DESC'),
      );
      expect(server.requests.single.queryParameters['categoryId'], 'c1');
    });

    test('offers a next page while the server has more', () async {
      final (repository, _) = _api(
        (_) => {
          'total': 90,
          'items': [_item('a', 20), _item('b', 15)],
        },
      );
      expect((await repository.all()).nextOffset, 2);
    });
  });

  testWidgets('the strip shows the offers in order and opens the details', (
    t,
  ) async {
    phone(t);
    final repository = _Repository()
      ..topOffers = [_offer('a', 10, featured: true), _offer('b', 40)];
    final controller = HomeDiscountsController(repository: repository);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(
        HomeDiscountsSection(
          controller: controller,
          appController: _appController(),
        ),
      ),
    );
    await controller.load();
    await t.pumpAndSettle();

    final cards = t
        .widgetList<HomeDiscountCard>(find.byType(HomeDiscountCard))
        .toList();
    expect(cards.map((c) => c.offer.discountPercent), [10, 40]);
    expect(find.text('مميز'), findsOneWidget);
    // The title stays on one line beside the view-all link.
    expect(t.getSize(find.text('أكبر الخصومات')).height, lessThan(34));

    await t.tap(find.byKey(const ValueKey('home-discount-a')));
    await t.pumpAndSettle();
    expect(find.byType(HomeOfferSheet), findsOneWidget);
    expect(find.textContaining('توفّر 100'), findsOneWidget);
    // No «إغلاق»: the sheet closes by a tap outside it (or a drag, or back).
    expect(find.text('إغلاق'), findsNothing);
    await t.tapAt(const Offset(187, 20));
    await t.pumpAndSettle();
    expect(find.byType(HomeOfferSheet), findsNothing);
  });

  Future<void> openStrip(
    WidgetTester t,
    int offers, {
    TextDirection direction = TextDirection.rtl,
  }) async {
    phone(t);
    final repository = _Repository()
      ..topOffers = [for (var i = 0; i < offers; i++) _offer('o$i', 50 - i)];
    final controller = HomeDiscountsController(repository: repository);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(
        HomeDiscountsSection(
          controller: controller,
          appController: _appController(),
        ),
        direction: direction,
      ),
    );
    await controller.load();
    await t.pumpAndSettle();
  }

  ScrollPosition position(WidgetTester t) => t
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(const Key('home-discounts-strip')),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  Finder activeDot(int index) =>
      find.byKey(Key('home-strip-dot-active-$index'));

  Finder dot(int index) => find.byKey(Key('home-strip-dot-$index'));

  Finder card(int index) => find.byKey(ValueKey('home-discount-o$index'));

  Finder strip() => find.byKey(const Key('home-discounts-strip'));

  /// One rest position: two cards and their two gaps, the Store grid's card
  /// width on this screen.
  double stepOf(WidgetTester t) =>
      2 *
      (JovxProductCard.widthFor(
            t.view.physicalSize.width / t.view.devicePixelRatio - 32,
          ) +
          HomeSnapStrip.spacing);

  /// Whether card [index] starts at the strip's leading edge (the right one in
  /// Arabic, the left one in English).
  bool atLeadingEdge(WidgetTester t, int index, TextDirection direction) {
    final edge = direction == TextDirection.rtl
        ? t.getRect(card(index)).right - t.getRect(strip()).right
        : t.getRect(card(index)).left - t.getRect(strip()).left;
    return edge.abs() < 1;
  }

  /// Swipes forward ([forward]) or back by a drag, or by a quick fling.
  Future<void> drag(
    WidgetTester t,
    double dx,
    TextDirection direction, {
    PointerDeviceKind device = PointerDeviceKind.touch,
    bool forward = true,
  }) async {
    // The strip starts at its leading edge: forward is rightwards in Arabic.
    final sign = (direction == TextDirection.rtl ? 1 : -1) * (forward ? 1 : -1);
    await t.drag(strip(), Offset(sign * dx, 0), kind: device);
    await t.pumpAndSettle();
  }

  Future<void> fling(
    WidgetTester t,
    double dx,
    TextDirection direction, {
    PointerDeviceKind device = PointerDeviceKind.touch,
    bool forward = true,
    double velocity = 800,
  }) async {
    final sign = (direction == TextDirection.rtl ? 1 : -1) * (forward ? 1 : -1);
    await t.fling(strip(), Offset(sign * dx, 0), velocity, deviceKind: device);
    await t.pumpAndSettle();
  }

  for (final direction in TextDirection.values) {
    for (final device in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
      testWidgets('a ${device.name} swipe moves two cards, $direction', (
        t,
      ) async {
        await openStrip(t, 8, direction: direction);
        // Eight cards, two and a bit visible: four places to rest.
        expect(activeDot(0), findsOneWidget);
        expect(dot(3), findsOneWidget);
        expect(dot(4), findsNothing);
        expect(find.byType(HomeDiscountCard), findsNWidgets(8));
        final step = stepOf(t);

        // A slow drag short of half a step goes back; past half moves two
        // cards on, the third card at the leading edge.
        await drag(t, 60, direction, device: device);
        expect(position(t).pixels, closeTo(0, 1));
        await drag(t, step / 2 + 30, direction, device: device);
        expect(position(t).pixels, closeTo(step, 1));
        expect(atLeadingEdge(t, 2, direction), isTrue);
        expect(activeDot(1), findsOneWidget);

        // A quick flick moves two cards more, however short: cards 5 and 6.
        await fling(t, 60, direction, device: device);
        expect(position(t).pixels, closeTo(step * 2, 1));
        expect(atLeadingEdge(t, 4, direction), isTrue);
        expect(activeDot(2), findsOneWidget);

        // Swiping back returns two cards, by a flick or by a drag.
        await fling(t, 60, direction, device: device, forward: false);
        expect(position(t).pixels, closeTo(step, 1));
        expect(atLeadingEdge(t, 2, direction), isTrue);
        expect(activeDot(1), findsOneWidget);
        await drag(t, step / 2 + 30, direction, device: device, forward: false);
        expect(position(t).pixels, closeTo(0, 1));
        expect(atLeadingEdge(t, 0, direction), isTrue);
        expect(activeDot(0), findsOneWidget);

        // A long swipe stops at the end, on the last dot.
        await drag(t, 3000, direction, device: device);
        expect(position(t).pixels, closeTo(position(t).maxScrollExtent, 1));
        expect(activeDot(3), findsOneWidget);
        // Back from the end is one rest position, two cards.
        await fling(t, 60, direction, device: device, forward: false);
        expect(position(t).pixels, closeTo(step * 2, 1));
        expect(activeDot(2), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a fling never skips a rest position, $direction', (t) async {
      await openStrip(t, 8, direction: direction);
      final step = stepOf(t);
      final end = position(t).maxScrollExtent;
      final stops = [0.0, step, step * 2, end];
      for (var i = 1; i < stops.length; i++) {
        await fling(t, 100, direction, velocity: 6000);
        expect(position(t).pixels, closeTo(stops[i], 1), reason: 'forward $i');
        expect(activeDot(i), findsOneWidget);
      }
      for (var i = stops.length - 2; i >= 0; i--) {
        await fling(t, 100, direction, forward: false, velocity: 6000);
        expect(position(t).pixels, closeTo(stops[i], 1), reason: 'back $i');
        expect(activeDot(i), findsOneWidget);
      }
    });

    testWidgets('seven cards rest on 0, 2, 4 and the end, $direction', (
      t,
    ) async {
      await openStrip(t, 7, direction: direction);
      final step = stepOf(t);
      expect(activeDot(0), findsOneWidget);
      expect(dot(3), findsOneWidget);
      expect(dot(4), findsNothing);

      await fling(t, 60, direction);
      expect(position(t).pixels, closeTo(step, 1));
      expect(atLeadingEdge(t, 2, direction), isTrue);
      await fling(t, 60, direction);
      expect(position(t).pixels, closeTo(step * 2, 1));
      expect(atLeadingEdge(t, 4, direction), isTrue);
      await fling(t, 60, direction);
      // The end of the strip: the last two cards are in view.
      expect(position(t).pixels, closeTo(position(t).maxScrollExtent, 1));
      expect(activeDot(3), findsOneWidget);
      final view = t.getRect(strip());
      expect(view.contains(t.getRect(card(6)).center), isTrue);
      expect(view.contains(t.getRect(card(5)).center), isTrue);
      expect(view.contains(t.getRect(card(4)).center), isFalse);
      expect(t.takeException(), isNull);
    });

    testWidgets('three cards have two rest positions, $direction', (t) async {
      await openStrip(t, 3, direction: direction);
      expect(activeDot(0), findsOneWidget);
      expect(dot(1), findsOneWidget);
      expect(dot(2), findsNothing);

      await fling(t, 60, direction);
      expect(position(t).pixels, closeTo(position(t).maxScrollExtent, 1));
      expect(activeDot(1), findsOneWidget);
      await fling(t, 60, direction, forward: false);
      expect(position(t).pixels, closeTo(0, 1));
      expect(activeDot(0), findsOneWidget);
    });

    testWidgets('cards that all fit need no dots, $direction', (t) async {
      await openStrip(t, 2, direction: direction);
      expect(activeDot(0), findsNothing);
      expect(dot(1), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.label ?? '').contains('من'),
        ),
        findsNothing,
      );
    });
  }

  testWidgets('the dots are announced by rest position, not by card', (
    t,
  ) async {
    await openStrip(t, 8);
    Finder label(String text) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == text,
    );
    expect(label('الموضع 1 من 4'), findsOneWidget);
    await fling(t, 60, TextDirection.rtl);
    expect(label('الموضع 2 من 4'), findsOneWidget);
  });

  testWidgets('a failure can be retried and an empty list says so', (t) async {
    phone(t);
    final repository = _Repository()..fail = true;
    final controller = HomeDiscountsController(repository: repository);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(
        HomeDiscountsSection(
          controller: controller,
          appController: _appController(),
        ),
      ),
    );
    await controller.load();
    await t.pumpAndSettle();
    expect(find.textContaining('إعادة المحاولة'), findsOneWidget);
    expect(find.byKey(const Key('home-discounts-all')), findsNothing);

    repository.fail = false;
    await t.tap(find.textContaining('إعادة المحاولة'));
    await t.pumpAndSettle();
    expect(find.text('لا توجد خصومات متاحة حالياً.'), findsOneWidget);
  });

  testWidgets('view all pages through the list and filters on the server', (
    t,
  ) async {
    phone(t, const Size(390, 1600));
    final repository = _Repository()
      ..pages = {
        (null, 0): HomeOfferPage([
          _offer('a', 40),
          _offer('b', 30, category: 'c2'),
        ], nextOffset: 2),
        (null, 2): HomeOfferPage([_offer('c', 20)]),
        ('c2', 0): HomeOfferPage([_offer('b', 30, category: 'c2')]),
      };
    await t.pumpWidget(
      MaterialApp(
        home: HomeDiscountsScreen(
          repository: repository,
          appController: _appController(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(HomeDiscountCard), findsNWidgets(3));
    expect(repository.asked, [(null, 0), (null, 2)]);

    await t.tap(find.widgetWithText(ChoiceChip, 'ملابس'));
    await t.pumpAndSettle();
    expect(find.byType(HomeDiscountCard), findsOneWidget);
    expect(repository.asked.last, ('c2', 0));
    // The categories stay available while one is selected.
    expect(find.widgetWithText(ChoiceChip, 'وجبات'), findsOneWidget);
  });

  testWidgets('view all opens with the Home offers, then the rest once', (
    t,
  ) async {
    phone(t, const Size(390, 1600));
    final repository = _Repository()
      ..topOffers = [_offer('low', 10), _offer('high', 40)]
      ..pages = {
        (null, 0): HomeOfferPage([
          _offer('high', 40),
          _offer('mid', 30),
        ], nextOffset: 2),
        (null, 2): HomeOfferPage([_offer('low', 10), _offer('tail', 5)]),
        ('c1', 0): HomeOfferPage([_offer('high', 40), _offer('low', 10)]),
      };
    await t.pumpWidget(
      MaterialApp(
        home: HomeDiscountsScreen(
          repository: repository,
          appController: _appController(),
        ),
      ),
    );
    await t.pumpAndSettle();
    List<int> shown() => t
        .widgetList<HomeDiscountCard>(find.byType(HomeDiscountCard))
        .map((card) => card.offer.discountPercent)
        .toList();
    // Home's two in Home's order, then what is new, never repeated.
    expect(shown(), [10, 40, 30, 5]);

    // One category is simply biggest first.
    await t.tap(find.widgetWithText(ChoiceChip, 'وجبات'));
    await t.pumpAndSettle();
    expect(shown(), [40, 10]);

    await t.tap(find.widgetWithText(ChoiceChip, 'الكل'));
    await t.pumpAndSettle();
    expect(shown(), [10, 40, 30, 5]);
  });

  for (final settings in [(320.0, 1.0), (320.0, 2.0), (390.0, 1.3)]) {
    testWidgets(
      'card and details fit ${settings.$1} at text scale ${settings.$2}',
      (t) async {
        phone(t, Size(settings.$1, 900));
        const offer = HomeOffer(
          id: 'long',
          name: 'منتج باسم طويل جداً لا يتسع في السطر',
          storeName: 'متجر باسم طويل جداً لا يتسع في السطر',
          price: 125000000,
          memberPrice: 99000000,
          discountPercent: 21,
          points: 1000000,
          featured: true,
        );
        await t.pumpWidget(
          _app(
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(width: 154, child: HomeDiscountCard.offer(offer)),
            ),
            textScale: settings.$2,
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.pumpWidget(
          _app(const HomeOfferSheet(offer: offer), textScale: settings.$2),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      },
    );
  }
}
