import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' hide PartnerSummary;
import 'package:jovx_flutter_clean/features/ads/data/api_sponsored_ads_repository.dart';
import 'package:jovx_flutter_clean/features/ads/domain/sponsored_ads.dart';
import 'package:jovx_flutter_clean/features/ads/presentation/sponsored_ad_banner.dart';
import 'package:jovx_flutter_clean/features/ads/presentation/sponsored_ad_destination.dart';
import 'package:jovx_flutter_clean/features/ads/presentation/sponsored_ads_controller.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    bodies.add(
      options.data is String
          ? jsonDecode(options.data as String)
          : options.data,
    );
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

class _Ads implements SponsoredAdsRepository {
  _Ads(this.answer);
  final List<SponsoredAd> answer;
  final events = <(String, AdEventKind)>[];
  @override
  Future<List<SponsoredAd>> ads(AdSlot slot) async => answer;
  @override
  Future<void> record(SponsoredAd ad, AdEventKind kind) async =>
      events.add((ad.id, kind));
}

/// Nothing the first time, as after a failed request; then the ads.
class _LateAds extends _Ads {
  _LateAds(super.answer);
  int asked = 0;
  @override
  Future<List<SponsoredAd>> ads(AdSlot slot) async =>
      asked++ == 0 ? const [] : answer;
}

SponsoredAd _ad(
  String id, {
  AdDestination destination = AdDestination.partner,
}) => SponsoredAd(
  id: id,
  slot: AdSlot.homeTop,
  title: 'إعلان $id',
  imageUrl: 'http://img/$id.png',
  destination: destination,
  storeId: 'store-$id',
);

void main() {
  group('ApiSponsoredAdsRepository', () {
    late _Server server;
    late ApiSponsoredAdsRepository repository;

    void serve(ResponseBody Function(RequestOptions) respond) {
      server = _Server(respond);
      // The shared client drops null values, as the app's Dio does.
      final dio = createJovxDio(baseUrl: 'http://api', tokens: _NoTokens())
        ..httpClientAdapter = server;
      repository = ApiSponsoredAdsRepository(
        api: JovxApi(dio),
        baseUrl: 'http://api',
      );
    }

    test('reads an answer whose optional fields are null', () async {
      serve(
        (_) => _json(200, {
          'items': [
            {
              'id': 'c1',
              'placement': 'HOME_TOP',
              'title': 'عرض',
              'subtitle': null,
              'imageUrl': '/api/v1/public/images/ads/c1/a.png',
              'destinationType': 'NONE',
              'destinationId': null,
              'storeId': null,
            },
            {
              'id': 'c2',
              'placement': 'HOME_TOP',
              'title': 'شريك',
              'subtitle': 'خصم',
              'imageUrl': 'https://cdn/b.png',
              'destinationType': 'PARTNER',
              'destinationId': 's1',
              'storeId': 's1',
            },
          ],
        }),
      );
      final ads = await repository.ads(AdSlot.homeTop);
      expect(server.requests.single.queryParameters['placement'], 'HOME_TOP');
      expect(ads, hasLength(2));
      expect(ads.first.subtitle, '');
      expect(ads.first.destination, AdDestination.none);
      expect(
        ads.first.imageUrl,
        'http://api/api/v1/public/images/ads/c1/a.png',
      );
      expect(ads.last.destination, AdDestination.partner);
      expect(ads.last.storeId, 's1');
      expect(ads.last.imageUrl, 'https://cdn/b.png');
    });

    test('the points place is read on the member route', () async {
      serve((_) => _json(200, {'items': []}));
      expect(await repository.ads(AdSlot.pointsTop), isEmpty);
      expect(server.requests.single.path, '/api/v1/member/ads/points');
      expect(server.requests.single.queryParameters, isEmpty);
    });

    test('a failing or older server gives no ads', () async {
      serve((_) => _json(404, {'code': 'NOT_FOUND'}));
      expect(await repository.ads(AdSlot.storeTop), isEmpty);
    });

    test('a click is sent with a fresh event id', () async {
      serve((_) => ResponseBody.fromString('', 204));
      await repository.record(_ad('c1'), AdEventKind.click);
      final body = server.bodies.single as Map;
      expect(server.requests.single.path, '/api/v1/public/ads/events');
      expect(body['campaignId'], 'c1');
      expect(body['placement'], 'HOME_TOP');
      expect(body['type'], 'CLICK');
      expect(
        body['eventId'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });

    test('a lost event never throws', () async {
      serve((_) => _json(500, {}));
      await repository.record(_ad('c1'), AdEventKind.view);
    });
  });

  group('SponsoredAdBanner', () {
    late _Ads repository;
    late SponsoredAdsController controller;
    late List<SponsoredAd> opened;
    late bool opens;
    Completer<void>? hold;
    late ValueNotifier<bool> tabShown;

    Widget picture(SponsoredAd ad, VoidCallback loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => loaded());
      return const ColoredBox(color: Color(0xFF0F3D32));
    }

    Widget neverLoads(SponsoredAd ad, VoidCallback loaded) =>
        const ColoredBox(color: Color(0xFF0F3D32));

    Future<void> pump(
      WidgetTester tester,
      List<SponsoredAd> answer, {
      AdSlot slot = AdSlot.homeTop,
      double above = 0,
      AdImageBuilder? image,
      bool screenReader = false,
    }) async {
      repository = _Ads(answer);
      controller = SponsoredAdsController(slot, repository: repository);
      addTearDown(controller.dispose);
      opened = [];
      opens = true;
      hold = null;
      tabShown = ValueNotifier(true);
      await controller.load();
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(400, 800),
              accessibleNavigation: screenReader,
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: ValueListenableBuilder<bool>(
                valueListenable: tabShown,
                builder: (_, shown, child) =>
                    TickerMode(enabled: shown, child: child!),
                child: Scaffold(
                  body: ListView(
                    children: [
                      SizedBox(height: above),
                      SponsoredAdBanner(
                        controller: controller,
                        imageBuilder: image ?? picture,
                        onOpen: (ad) async {
                          opened.add(ad);
                          await hold?.future;
                          return opens;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    List<(String, AdEventKind)> views() =>
        repository.events.where((e) => e.$2 == AdEventKind.view).toList();
    List<(String, AdEventKind)> clicks() =>
        repository.events.where((e) => e.$2 == AdEventKind.click).toList();

    testWidgets('nothing at all while the place has no ad', (tester) async {
      await pump(tester, const []);
      expect(find.byKey(const ValueKey('sponsored-HOME_TOP')), findsNothing);
      expect(find.text(adLabel), findsNothing);
    });

    testWidgets('one ad shows its title and the ad label; a tap opens it', (
      tester,
    ) async {
      await pump(tester, [_ad('a')]);
      expect(find.text('إعلان a'), findsOneWidget);
      expect(find.text(adLabel), findsOneWidget);
      expect(views(), [('a', AdEventKind.view)]);
      await tester.tap(find.text('إعلان a'));
      await tester.pump();
      expect(opened.single.id, 'a');
      expect(clicks(), [('a', AdEventKind.click)]);
    });

    testWidgets(
      'a view waits for the picture: one that never loads is not seen',
      (tester) async {
        await pump(tester, [_ad('a')], image: neverLoads);
        expect(find.text('إعلان a'), findsOneWidget);
        expect(views(), isEmpty);
      },
    );

    testWidgets('a banner below the screen is seen only once scrolled to', (
      tester,
    ) async {
      await pump(tester, [_ad('a')], above: 1500);
      expect(views(), isEmpty);
      await tester.drag(find.byType(ListView), const Offset(0, -1400));
      await tester.pump();
      await tester.pump();
      expect(views(), [('a', AdEventKind.view)]);
    });

    testWidgets('rebuilds and a reload count the view once', (tester) async {
      await pump(tester, [_ad('a')]);
      await controller.load();
      await tester.pump();
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, -5));
      await tester.pump();
      await tester.pump();
      expect(views(), [('a', AdEventKind.view)]);
    });

    testWidgets('showing the tab again is a new visit and counts again', (
      tester,
    ) async {
      await pump(tester, [_ad('a')]);
      tabShown.value = false;
      await tester.pump();
      await tester.pump();
      expect(views(), hasLength(1), reason: 'a hidden tab counts nothing');
      tabShown.value = true;
      await tester.pump();
      await tester.pump();
      expect(views(), [('a', AdEventKind.view), ('a', AdEventKind.view)]);
    });

    testWidgets('a partner page that cannot open is not a click', (
      tester,
    ) async {
      await pump(tester, [_ad('a')]);
      opens = false;
      await tester.tap(find.text('إعلان a'));
      await tester.pump();
      expect(opened.single.id, 'a');
      expect(clicks(), isEmpty);
    });

    testWidgets(
      'a second tap during the lookup starts nothing and counts once',
      (tester) async {
        await pump(tester, [_ad('a')]);
        hold = Completer<void>();
        await tester.tap(find.text('إعلان a'));
        await tester.pump();
        await tester.tap(find.text('إعلان a'));
        await tester.pump();
        expect(opened, hasLength(1));
        expect(clicks(), isEmpty);
        hold!.complete();
        await tester.pump();
        expect(clicks(), [('a', AdEventKind.click)]);
      },
    );

    testWidgets('an open that throws is not a click and does not crash', (
      tester,
    ) async {
      await pump(tester, [_ad('a')]);
      hold = Completer<void>();
      await tester.tap(find.text('إعلان a'));
      await tester.pump();
      hold!.completeError(StateError('boom'));
      await tester.pump();
      expect(clicks(), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an ad without a destination counts the click only', (
      tester,
    ) async {
      await pump(tester, [_ad('n', destination: AdDestination.none)]);
      await tester.tap(find.text('إعلان n'));
      await tester.pump();
      expect(opened, isEmpty);
      expect(clicks(), [('n', AdEventKind.click)]);
    });

    testWidgets('quick repeated taps count one click', (tester) async {
      await pump(tester, [_ad('n', destination: AdDestination.none)]);
      await tester.tap(find.text('إعلان n'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('إعلان n'));
      await tester.pump();
      expect(clicks(), hasLength(1));
    });

    testWidgets('the ad reads as a button with its title', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, [_ad('a')]);
      expect(
        tester.getSemantics(find.byKey(const ValueKey('sponsored-ad-a'))),
        matchesSemantics(
          label: '$adLabel: إعلان a',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets(
      'the carousel shows dots, turns by itself and counts each ad once',
      (tester) async {
        await pump(tester, [_ad('1'), _ad('2'), _ad('3')]);
        expect(find.byType(AnimatedContainer), findsNWidgets(3));
        expect(find.text('إعلان 1'), findsOneWidget);
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
        expect(find.text('إعلان 2'), findsOneWidget);
        expect(views(), [('1', AdEventKind.view), ('2', AdEventKind.view)]);
      },
    );

    testWidgets('the carousel does not turn by itself for screen readers', (
      tester,
    ) async {
      await pump(tester, [_ad('1'), _ad('2')], screenReader: true);
      await tester.pump(const Duration(seconds: 13));
      await tester.pumpAndSettle();
      expect(find.text('إعلان 1'), findsOneWidget);
    });

    // Home, Store and the partners list share one widget, so every place
    // swipes, turns by itself and shows dots.
    for (final slot in AdSlot.values) {
      testWidgets(
        '${slot.wire}: several ads show dots and turn by themselves',
        (tester) async {
          await pump(tester, [_ad('1'), _ad('2')], slot: slot);
          expect(find.byType(PageView), findsOneWidget);
          expect(find.byType(AnimatedContainer), findsNWidgets(2));
          expect(find.text('إعلان 1'), findsOneWidget);
          await tester.pump(const Duration(seconds: 6));
          await tester.pumpAndSettle();
          expect(find.text('إعلان 2'), findsOneWidget);
          expect(views(), [('1', AdEventKind.view), ('2', AdEventKind.view)]);
        },
      );

      testWidgets('${slot.wire}: a swipe turns the page, RTL-correct, and a '
          'tap opens the ad that shows', (tester) async {
        await pump(tester, [_ad('1'), _ad('2')], slot: slot);
        // In RTL the next ad comes from the left: drag towards the right.
        await tester.drag(find.byType(PageView), const Offset(600, 0));
        await tester.pumpAndSettle();
        expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page,
          1,
        );
        expect(views(), [('1', AdEventKind.view), ('2', AdEventKind.view)]);
        await tester.tap(find.byKey(const ValueKey('sponsored-ad-2')));
        await tester.pump();
        expect(opened.map((ad) => ad.id), ['2']);
        expect(clicks(), [('2', AdEventKind.click)]);
        // A swipe the other way goes back to the first ad.
        await tester.drag(find.byType(PageView), const Offset(-600, 0));
        await tester.pumpAndSettle();
        expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page,
          0,
        );
      });

      testWidgets('${slot.wire}: one ad shows alone, with no dots and no '
          'pages', (tester) async {
        await pump(tester, [_ad('1')], slot: slot);
        expect(find.text('إعلان 1'), findsOneWidget);
        expect(find.byType(PageView), findsNothing);
        expect(find.byType(AnimatedContainer), findsNothing);
        await tester.pump(const Duration(seconds: 13));
        expect(find.text('إعلان 1'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('sponsored-ad-1')));
        await tester.pump();
        expect(opened.map((ad) => ad.id), ['1']);
      });
    }
  });

  test('scrolling back to an empty banner does not ask at once', () async {
    final repo = _LateAds([_ad('a')]);
    final controller = SponsoredAdsController(
      AdSlot.homeTop,
      repository: repo,
    );
    addTearDown(controller.dispose);
    await controller.load();
    controller.newVisit();
    await pumpEventQueue();
    expect(repo.asked, 1);
  });

  test('a visit with nothing to show asks for the ads again', () async {
    final repo = _LateAds([_ad('a')]);
    final controller = SponsoredAdsController(
      AdSlot.homeTop,
      repository: repo,
      retryGap: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.ads, isEmpty);

    controller.newVisit();
    await pumpEventQueue();
    expect(controller.ads, hasLength(1));

    controller.newVisit();
    await pumpEventQueue();
    expect(repo.asked, 2);
  });

  test('a load answered after the screen closed changes nothing', () async {
    final controller = SponsoredAdsController(
      AdSlot.homeTop,
      repository: _Ads([_ad('a')]),
    );
    final load = controller.load();
    controller.dispose();
    await load;
    expect(controller.ads, isEmpty);
  });

  test('an ad store is matched to its catalog partner by branch or id', () {
    PartnerSummary partner(String id, List<String> branches) => PartnerSummary(
      id: id,
      slug: id,
      name: id,
      category: '',
      discount: 0,
      imageUrl: '',
      description: '',
      location: '',
      featured: false,
      branches: [
        for (final branch in branches)
          PartnerBranch.fromJson({'id': branch, 'name': branch}),
      ],
    );
    final partners = [
      partner('p1', ['b1', 'b2']),
      partner('p2', []),
    ];
    expect(partnerForStore('b2', partners)?.id, 'p1');
    expect(partnerForStore('p2', partners)?.id, 'p2');
    expect(partnerForStore('missing', partners), isNull);
    expect(partnerForStore('', partners), isNull);
  });

  group('openSponsoredAd', () {
    PartnerSummary legacy(
      String id,
      String name, [
      List<String> branches = const [],
    ]) => PartnerSummary(
      id: id,
      slug: id,
      name: name,
      category: '',
      discount: 0,
      imageUrl: '',
      description: '',
      location: '',
      featured: false,
      branches: [
        for (final branch in branches)
          PartnerBranch.fromJson({'id': branch, 'name': branch}),
      ],
    );

    SponsoredAd partnerAd(String storeId) => SponsoredAd(
      id: 'ad',
      slot: AdSlot.homeTop,
      title: 't',
      imageUrl: 'http://img/a.png',
      destination: AdDestination.partner,
      storeId: storeId,
    );

    late JovxController controller;
    late List<Route<dynamic>> pushed;
    late Future<bool> Function(SponsoredAd, PartnerDirectoryRepository) open;

    Future<void> pump(
      WidgetTester tester,
      List<PartnerSummary> partners,
    ) async {
      controller = JovxController()
        ..catalog = PublicCatalog(partners: partners, membershipPrice: 0);
      pushed = [];
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [_Observer(pushed)],
          home: Builder(
            builder: (context) {
              open = (ad, directory) => openSponsoredAd(
                context,
                controller,
                ad,
                directory: directory,
              );
              return const SizedBox();
            },
          ),
        ),
      );
      pushed.clear();
    }

    PartnerDetailsScreen screenOf(WidgetTester tester) {
      final route = pushed.single as MaterialPageRoute<dynamic>;
      return route.builder(tester.element(find.byType(SizedBox)))
          as PartnerDetailsScreen;
    }

    testWidgets('a legacy match opens at once, without reading the directory', (
      tester,
    ) async {
      await pump(tester, [
        legacy('p1', 'مطعم', ['b1']),
      ]);
      final directory = _Directory(const []);
      final future = open(partnerAd('b1'), directory);
      // Pushed before any wait.
      expect(pushed, hasLength(1));
      expect(await future, isTrue);
      expect(directory.asked, isEmpty);
      expect(screenOf(tester).partner.id, 'p1');
      expect(screenOf(tester).springPartnerId, isNull);
    });

    testWidgets(
      'no legacy match: the Spring store opens with its partner id and tier',
      (tester) async {
        await pump(tester, [legacy('p1', 'آخر')]);
        final directory = _Directory([
          const DirectoryStore(id: 'other', name: 'غيره'),
          const DirectoryStore(
            id: 's1',
            name: 'مطعم التقوى',
            tier: PartnerTier.gold,
            partnerId: 'sp1',
          ),
        ]);
        expect(await open(partnerAd('s1'), directory), isTrue);
        expect(directory.asked, ['s1'], reason: 'one read of that store');
        final screen = screenOf(tester);
        expect(screen.partner.name, 'مطعم التقوى');
        expect(screen.springPartnerId, 'sp1');
        expect(screen.tier, PartnerTier.gold);
      },
    );

    testWidgets('a store that is not found opens nothing', (tester) async {
      await pump(tester, const []);
      final directory = _Directory([const DirectoryStore(id: 'x', name: 'x')]);
      expect(await open(partnerAd('s1'), directory), isFalse);
      expect(pushed, isEmpty);
    });

    testWidgets('a failing directory opens nothing and does not crash', (
      tester,
    ) async {
      await pump(tester, const []);
      expect(
        await open(partnerAd('s1'), _Directory(const [], fails: true)),
        isFalse,
      );
      expect(
        await open(
          partnerAd('s1'),
          _Directory(const [], fails: true, unavailable: true),
        ),
        isFalse,
      );
      expect(pushed, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a product ad opens nothing and reads nothing', (tester) async {
      await pump(tester, const []);
      final directory = _Directory(const []);
      expect(
        await open(
          SponsoredAd(
            id: 'p',
            slot: AdSlot.homeTop,
            title: 't',
            imageUrl: '',
            destination: AdDestination.product,
            storeId: 's1',
          ),
          directory,
        ),
        isFalse,
      );
      expect(directory.asked, isEmpty);
      expect(pushed, isEmpty);
    });
  });
}

class _Observer extends NavigatorObserver {
  _Observer(this.pushed);
  final List<Route<dynamic>> pushed;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushed.add(route);
}

class _Directory implements PartnerDirectoryRepository {
  _Directory(this.known, {this.fails = false, this.unavailable = false});

  /// The stores the server has.
  final List<DirectoryStore> known;
  final bool fails;
  final bool unavailable;

  /// The store ids asked for, in order.
  final asked = <String>[];

  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async {
    asked.add(storeId);
    if (unavailable) throw const PartnerDirectoryUnavailable();
    if (fails) throw StateError('network');
    for (final store in known) {
      if (store.id == storeId) return store;
    }
    return null;
  }

  @override
  Future<DirectoryPage> stores({
    double? latitude,
    double? longitude,
    int offset = 0,
    int? limit,
    int? seed,
    DirectoryFilters filters = const DirectoryFilters(),
  }) async => throw StateError('the ads read one store, not the list');

  @override
  Future<List<StoreCategory>> categories() async => const [];
}
