import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/store/data/store_products_repository.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_products_controller.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The server the Store's own repository talks to: it records every request
/// and answers a page of products, or 400 to the random order when it is an
/// older server.
class _Server implements HttpClientAdapter {
  _Server({this.old = false});
  final bool old;
  final requests = <RequestOptions>[];

  Iterable<RequestOptions> get lists =>
      requests.where((r) => r.path.endsWith('/products'));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    final refused = old && options.queryParameters['sort'] == 'RANDOM';
    final Object body;
    if (options.path.endsWith('/product-categories')) {
      body = [
        {'id': 'c1', 'name': 'وجبات'},
      ];
    } else if (options.path.endsWith('/products')) {
      body = {
        'total': 1,
        'offset': 0,
        'limit': 20,
        'items': [
          {
            'id': 'p1',
            'name': 'منتج 1',
            'storeName': 'متجر',
            'priceAmount': 1000,
            'memberPriceAmount': 900,
            'discountPercent': 10,
            'points': 80,
            'outOfStock': false,
            'imageUrls': <String>[],
          },
        ],
      };
    } else {
      body = <String, Object?>{};
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      refused ? 400 : 200,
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('IBMPlexSansArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
    await font.load();
  });

  Future<_Server> pump(
    WidgetTester tester, {
    bool member = false,
    bool old = false,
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
    final server = _Server(old: old);
    final dio = spring.createJovxDio(
      baseUrl: 'http://test',
      tokens: _NoTokens(),
    )..httpClientAdapter = server;
    final controller = member ? _MemberController() : _GuestController();
    addTearDown(controller.dispose);
    final store = StoreProductsController(
      source: StoreProductsRepository(
        api: spring.JovxApi(dio),
        signedIn: () => controller.loggedIn,
      ),
      randomSeed: () => 4242,
    );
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
    return server;
  }

  /// How many nodes of the semantics tree a screen reader reaches that say
  /// «الكل».
  int readLabels(WidgetTester tester) {
    var count = 0;
    void visit(SemanticsNode node) {
      if (node.label.trim() == 'الكل') count++;
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    // The tree the screen reader gets: the root owner has none in tests.
    // ignore: deprecated_member_use
    visit(tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
    return count;
  }

  /// Lets the requests on their way be answered.
  Future<void> answered(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Map<String, dynamic> lastList(_Server server) =>
      server.lists.last.queryParameters;

  for (final member in [false, true]) {
    final who = member ? 'a member' : 'a guest';
    final route = member
        ? '/api/v1/member/products'
        : '/api/v1/public/products';

    testWidgets(
      '$who: the original state asks the random order with one seed',
      (tester) async {
        final server = await pump(tester, member: member);

        expect(server.lists.length, 1);
        expect(server.lists.single.path, route);
        expect(lastList(server)['sort'], 'RANDOM');
        expect(lastList(server)['seed'], 4242);
        expect(lastList(server)['offset'], 0);
        expect(find.text('منتج 1'), findsOneWidget);
      },
    );

    testWidgets('$who: a search in the default order is random with a seed', (
      tester,
    ) async {
      final server = await pump(tester, member: member);

      await tester.enterText(find.byKey(const Key('store-search')), 'قهوة');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(lastList(server)['q'], 'قهوة');
      expect(lastList(server)['sort'], 'RANDOM');
      expect(lastList(server).containsKey('seed'), isTrue);
    });

    testWidgets('$who: a chosen order keeps its own sort, no seed', (
      tester,
    ) async {
      final server = await pump(tester, member: member);

      await tester.tap(find.byKey(const Key('store-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الأعلى نقاطاً'));
      await tester.pump();
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();

      expect(lastList(server)['sort'], 'POINTS_DESC');
      expect(lastList(server).containsKey('seed'), isFalse);
    });

    testWidgets('$who: the stock filter keeps the recommended order, no seed', (
      tester,
    ) async {
      final server = await pump(tester, member: member);

      await tester.tap(find.byKey(const Key('store-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('store-filter-in-stock')));
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();

      expect(lastList(server)['inStock'], true);
      expect(lastList(server)['sort'], 'RECOMMENDED');
      expect(lastList(server).containsKey('seed'), isFalse);
    });

    testWidgets("$who: Home's biggest discounts request keeps its sort, no "
        'seed', (tester) async {
      final server = await pump(tester, member: member);

      StoreScreen.requestBiggestDiscount();
      await answered(tester);

      expect(lastList(server)['sort'], 'DISCOUNT_PERCENT_DESC');
      expect(lastList(server).containsKey('seed'), isFalse);
    });
  }

  testWidgets('a member in favourites keeps the recommended order, no seed', (
    tester,
  ) async {
    final server = await pump(tester, member: true);

    await tester.tap(find.byKey(const Key('store-favorites')));
    await answered(tester);

    expect(server.lists.last.path, '/api/v1/member/products');
    expect(lastList(server)['favouritesOnly'], true);
    expect(lastList(server)['sort'], 'RECOMMENDED');
    expect(lastList(server).containsKey('seed'), isFalse);
  });

  testWidgets('a category is one flat random list with its own seed, and a '
      'search inside it asks a new one (no sections)', (tester) async {
    final server = await pump(tester);
    final openingSeed = lastList(server)['seed'];

    await tester.tap(find.byKey(const ValueKey('store-category-c1')));
    await answered(tester);

    expect(
      server.requests.any((r) => r.path.endsWith('/by-partner')),
      isFalse,
      reason: 'the partner sections are not asked any more',
    );
    expect(lastList(server)['categoryId'], 'c1');
    expect(lastList(server)['sort'], 'RANDOM');
    final categorySeed = lastList(server)['seed'];
    expect(categorySeed, isNotNull);
    expect(openingSeed, isNotNull);

    await tester.enterText(find.byKey(const Key('store-search')), 'قهوة');
    await tester.pump(const Duration(milliseconds: 500));
    await answered(tester);

    expect(lastList(server)['categoryId'], 'c1');
    expect(lastList(server)['q'], 'قهوة');
    expect(lastList(server)['sort'], 'RANDOM');
    expect(lastList(server).containsKey('seed'), isTrue);
  });

  testWidgets('an older server that refuses RANDOM: the page still shows its '
      'products, the next listing does not ask RANDOM again', (tester) async {
    final server = await pump(tester, old: true);

    expect(
      [for (final r in server.lists) r.queryParameters['sort']],
      ['RANDOM', 'RECOMMENDED'],
    );
    expect(find.text('منتج 1'), findsOneWidget);
    expect(find.text('تعذر تحميل منتجات الشركاء'), findsNothing);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pump(const Duration(seconds: 1));
    await answered(tester);

    expect(
      [for (final r in server.lists) r.queryParameters['sort']],
      ['RANDOM', 'RECOMMENDED', 'RECOMMENDED'],
    );
    expect(find.text('منتج 1'), findsOneWidget);
  });

  testWidgets('the order «الكل» and the category chip «الكل» never read '
      'together: the sheet hides the page behind it', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    expect(readLabels(tester), 1, reason: 'the category chip');

    await tester.tap(find.byKey(const Key('store-filter')));
    await tester.pumpAndSettle();

    expect(find.text('الترتيب'), findsOneWidget);
    expect(find.text('الكل'), findsNWidgets(2), reason: 'both are built');
    expect(
      readLabels(tester),
      1,
      reason: 'only the order row is reachable while the sheet is open',
    );
    semantics.dispose();
  });
}
