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
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';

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
      options.data is String ? jsonDecode(options.data as String) : options.data,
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
      expect(ads.first.imageUrl, 'http://api/api/v1/public/images/ads/c1/a.png');
      expect(ads.last.destination, AdDestination.partner);
      expect(ads.last.storeId, 's1');
      expect(ads.last.imageUrl, 'https://cdn/b.png');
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
        matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')),
      );
    });

    test('a lost event never throws', () async {
      serve((_) => _json(500, {}));
      await repository.record(_ad('c1'), AdEventKind.view);
    });
  });

  group('SponsoredAdBanner', () {
    Future<(_Ads, SponsoredAdsController, List<SponsoredAd>)> pump(
      WidgetTester tester,
      List<SponsoredAd> answer, {
      bool carousel = false,
    }) async {
      final repository = _Ads(answer);
      final controller = SponsoredAdsController(
        AdSlot.homeTop,
        repository: repository,
      );
      addTearDown(controller.dispose);
      await controller.load();
      final opened = <SponsoredAd>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: ListView(
                children: [
                  SponsoredAdBanner(
                    controller: controller,
                    carousel: carousel,
                    onOpen: opened.add,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return (repository, controller, opened);
    }

    testWidgets('nothing at all while the place has no ad', (tester) async {
      await pump(tester, const []);
      expect(find.byKey(const ValueKey('sponsored-HOME_TOP')), findsNothing);
      expect(find.text('إعلان'), findsNothing);
    });

    testWidgets('one ad shows its title and the ad label; a tap opens it', (
      tester,
    ) async {
      final (repository, _, opened) = await pump(tester, [_ad('a')]);
      expect(find.text('إعلان a'), findsOneWidget);
      expect(find.text('إعلان'), findsOneWidget);
      expect(repository.events, [('a', AdEventKind.view)]);
      await tester.tap(find.text('إعلان a'));
      expect(opened.single.id, 'a');
      expect(repository.events.last, ('a', AdEventKind.click));
    });

    testWidgets('an ad without a destination counts the click only', (
      tester,
    ) async {
      final (repository, _, opened) = await pump(tester, [
        _ad('n', destination: AdDestination.none),
      ]);
      await tester.tap(find.text('إعلان n'));
      expect(opened, isEmpty);
      expect(repository.events.last, ('n', AdEventKind.click));
    });

    testWidgets('the carousel shows dots and turns by itself', (tester) async {
      final (repository, _, _) = await pump(tester, [
        _ad('1'),
        _ad('2'),
        _ad('3'),
      ], carousel: true);
      expect(find.byType(AnimatedContainer), findsNWidgets(3));
      expect(find.text('إعلان 1'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('إعلان 2'), findsOneWidget);
      expect(repository.events.map((e) => e.$1), containsAll(['1', '2']));
    });

    testWidgets('outside the carousel only the first ad shows', (tester) async {
      await pump(tester, [_ad('1'), _ad('2')]);
      expect(find.text('إعلان 1'), findsOneWidget);
      expect(find.text('إعلان 2'), findsNothing);
      expect(find.byType(AnimatedContainer), findsNothing);
    });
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
    final partners = [partner('p1', ['b1', 'b2']), partner('p2', [])];
    expect(partnerForStore('b2', partners)?.id, 'p1');
    expect(partnerForStore('p2', partners)?.id, 'p2');
    expect(partnerForStore('missing', partners), isNull);
    expect(partnerForStore('', partners), isNull);
  });
}
