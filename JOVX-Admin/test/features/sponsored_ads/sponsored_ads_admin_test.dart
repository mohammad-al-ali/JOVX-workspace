import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/data/api_sponsored_ads_admin_repository.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/domain/sponsored_ads_admin.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/sponsored_ads_admin_controller.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/ad_campaign_editor_screen.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/sponsored_ads_admin_screen.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_image_upload/testing.dart';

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

Map<String, Object?> _view(
  String id, {
  String? imageUrl,
  String status = 'ACTIVE',
  String destinationType = 'NONE',
  String? destinationId,
}) => {
  'id': id,
  'title': 'حملة $id',
  'subtitle': null,
  'imageUrl': imageUrl,
  'destinationType': destinationType,
  'destinationId': destinationId,
  'placements': ['HOME_TOP', 'STORE_TOP'],
  'startsAt': '2026-12-01T00:00:00Z',
  'endsAt': '2026-12-31T21:00:00Z',
  'priority': 50,
  'status': status,
  'inForce': true,
  'createdBy': 'admin',
  'createdAt': '2026-12-01T00:00:00Z',
  'updatedAt': '2026-12-01T00:00:00Z',
};

final _now = DateTime.utc(2026, 12, 4, 10);

AdCampaign _campaign(
  String id, {
  String image = 'http://img/a.jpg',
  AdCampaignState state = AdCampaignState.active,
  DateTime? startsAt,
  DateTime? endsAt,
}) => AdCampaign(
  id: id,
  title: 'حملة $id',
  imageUrl: image,
  places: const [AdPlace.homeTop],
  startsAt: startsAt ?? DateTime.utc(2026, 12, 1),
  endsAt: endsAt ?? DateTime.utc(2026, 12, 30),
  state: state,
);

class _Repo implements SponsoredAdsAdminRepository {
  _Repo(this.list);
  List<AdCampaign> list;
  var placeList = [
    for (final place in AdPlace.values)
      AdPlaceSwitch(place: place, enabled: true, campaignsInForce: 1),
  ];
  final created = <AdCampaignDraft>[];
  final uploaded = <(String, String)>[];
  final switched = <(AdPlace, bool)>[];
  final audiences = <AdAudience>[];

  @override
  Future<List<AdPlaceSwitch>> places() async => placeList;
  @override
  Future<AdPlaceSwitch> setPlace(
    AdPlace place, {
    required bool enabled,
    AdAudience? audience,
  }) async {
    switched.add((place, enabled));
    if (audience != null) audiences.add(audience);
    return AdPlaceSwitch(
      place: place,
      enabled: enabled,
      campaignsInForce: 0,
      audience: audience ?? AdAudience.all,
    );
  }

  @override
  Future<List<AdCampaign>> campaigns() async => list;
  @override
  Future<AdCampaign> create(AdCampaignDraft draft, {required String requestId}) async {
    created.add(draft);
    return _campaign('new', image: '');
  }

  @override
  Future<AdCampaign> update(String campaignId, AdCampaignDraft draft) async =>
      _campaign(campaignId);
  @override
  Future<AdCampaign> setState(String campaignId, AdCampaignState state) async =>
      _campaign(campaignId, state: state);
  @override
  Future<AdCampaign> uploadImage(
    String campaignId,
    String filePath, {
    void Function(double progress)? onProgress,
  }) async {
    uploaded.add((campaignId, filePath));
    return _campaign(campaignId);
  }

  @override
  Future<AdStats> stats(String campaignId) async =>
      const AdStats(views: 120, clicks: 7);
  @override
  Future<List<AdTargetOption>> searchPartners(String query) async => const [];
  @override
  Future<List<AdTargetOption>> searchProducts(String query) async => const [];
}

void main() {
  group('ApiSponsoredAdsAdminRepository', () {
    late _Server server;
    late ApiSponsoredAdsAdminRepository repository;

    void serve(ResponseBody Function(RequestOptions) respond) {
      server = _Server(respond);
      // The shared client drops null values, as the app's Dio does.
      final dio = createJovxDio(baseUrl: 'http://api', tokens: _NoTokens())
        ..httpClientAdapter = server;
      repository = ApiSponsoredAdsAdminRepository(JovxApi(dio), baseUrl: 'http://api');
    }

    test('reads campaigns whose optional fields are null', () async {
      serve(
        (_) => _json(200, {
          'items': [
            _view('c1', imageUrl: '/api/v1/public/images/ads/c1/a.jpg'),
            _view('c2', status: 'PAUSED', destinationType: 'PARTNER', destinationId: 'p1'),
          ],
          'total': 2,
          'offset': 0,
          'limit': 100,
        }),
      );
      final campaigns = await repository.campaigns();
      expect(campaigns, hasLength(2));
      expect(campaigns.first.subtitle, '');
      expect(campaigns.first.imageUrl, 'http://api/api/v1/public/images/ads/c1/a.jpg');
      expect(campaigns.first.places, [AdPlace.homeTop, AdPlace.storeTop]);
      expect(campaigns.last.imageUrl, '');
      expect(campaigns.last.state, AdCampaignState.paused);
      expect(campaigns.last.target, AdTarget.partner);
      expect(campaigns.last.targetId, 'p1');
    });

    test('a create sends the places in order, UTC times and no destination for NONE', () async {
      serve((_) => _json(201, _view('c9')));
      await repository.create(
        AdCampaignDraft(
          title: '  عرض  ',
          places: {AdPlace.storeTop, AdPlace.homeTop},
          startsAt: DateTime.utc(2026, 12, 5),
          endsAt: DateTime.utc(2026, 12, 20),
          priority: 70,
        ),
        requestId: 'r1',
      );
      final body = server.bodies.single as Map;
      expect(server.requests.single.path, '/api/v1/admin/ads/campaigns');
      expect(body['requestId'], 'r1');
      expect(body['title'], 'عرض');
      expect(body['placements'], ['HOME_TOP', 'STORE_TOP']);
      expect(body['destinationType'], 'NONE');
      expect(body.containsKey('destinationId'), isFalse);
      expect(body.containsKey('subtitle'), isFalse);
      expect(body['startsAt'], startsWith('2026-12-05T00:00:00'));
      expect(body['priority'], 70);
    });

    test('a server rule becomes its failure', () async {
      serve((_) => _json(400, {'code': 'AD_WINDOW_ENDED', 'message': 'x'}));
      await expectLater(
        repository.setState('c1', AdCampaignState.paused),
        throwsA(
          isA<AdAdminException>().having(
            (e) => e.failure,
            'failure',
            AdAdminFailure.windowEnded,
          ),
        ),
      );
    });

    test('ended partnerships are not offered as a destination', () async {
      serve(
        (_) => _json(200, [
          {'partnerId': 'p1', 'storeNames': ['مطعم الشام'], 'status': 'ACTIVE'},
          {'partnerId': 'p2', 'ownerName': 'سامر', 'status': 'TERMINATED'},
        ]),
      );
      final options = await repository.searchPartners(' شام ');
      expect(server.requests.single.queryParameters['q'], 'شام');
      expect(options.single.id, 'p1');
      expect(options.single.name, 'مطعم الشام');
    });
  });

  test('a campaign phase follows its status, window and picture', () {
    expect(_campaign('a').phaseAt(_now), AdPhase.running);
    expect(_campaign('a', image: '').phaseAt(_now), AdPhase.noImage);
    expect(
      _campaign('a', startsAt: DateTime.utc(2026, 12, 10)).phaseAt(_now),
      AdPhase.scheduled,
    );
    expect(
      _campaign('a', state: AdCampaignState.paused).phaseAt(_now),
      AdPhase.paused,
    );
    expect(
      _campaign('a', endsAt: DateTime.utc(2026, 12, 3)).phaseAt(_now),
      AdPhase.ended,
    );
    expect(
      _campaign('a', state: AdCampaignState.archived).phaseAt(_now),
      AdPhase.archived,
    );
  });

  test('the filter counts and lists each phase', () async {
    final controller = SponsoredAdsAdminController(
      _Repo([
        _campaign('run'),
        _campaign('soon', startsAt: DateTime.utc(2026, 12, 10)),
        _campaign('stop', state: AdCampaignState.paused),
        _campaign('old', state: AdCampaignState.archived),
      ]),
      clock: () => _now,
    );
    await controller.load();
    expect(controller.count(AdFilter.all), 3);
    expect(controller.count(AdFilter.ended), 1);
    controller.show(AdFilter.scheduled);
    expect(controller.campaigns.single.id, 'soon');
    expect(controller.stats.keys, containsAll(['run', 'stop']));
    expect(controller.stats.containsKey('soon'), isFalse);
  });

  group('SponsoredAdsAdminScreen', () {
    Future<_Repo> pump(WidgetTester tester, {Future<String?> Function()? pick}) async {
      final repo = _Repo([_campaign('run')]);
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sponsoredAdsAdminRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SponsoredAdsAdminScreen(
                clock: () => _now,
                pickImage: pick,
                cropImage: (_, source) async => source,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    /// A new campaign is opened from the shell's «+»: the editor on its own.
    Future<_Repo> openNew(WidgetTester tester, String picture) async {
      final repo = _Repo([]);
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => AdCampaignEditorScreen(
                        repository: repo,
                        clock: () => _now,
                        pickImage: () async => picture,
                        cropImage: (_, source) async => source,
                      ),
                    ),
                  ),
                  child: const Text('new'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('new'));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('chooses who sees the points place, and only that place', (tester) async {
      final repo = await pump(tester);
      expect(find.byKey(const Key('ads-audience')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ads-audience')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ads-audience-FAMILY')));
      await tester.pumpAndSettle();
      expect(repo.switched, [(AdPlace.pointsTop, true)]);
      expect(repo.audiences, [AdAudience.family]);
      expect(
        find.descendant(
          of: find.byKey(const Key('ads-audience')),
          matching: find.text(AdAudience.family.label),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows the place switches, the campaign and its counts', (tester) async {
      final repo = await pump(tester);
      expect(find.byKey(const ValueKey('ads-place-HOME_TOP')), findsOneWidget);
      expect(find.text('حملة run'), findsOneWidget);
      expect(find.text('تعمل الآن'), findsWidgets);
      expect(find.text('120 ظهور · 7 ضغطة'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('ads-place-STORE_TOP')),
          matching: find.byType(Switch),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.switched, [(AdPlace.storeTop, false)]);
      expect(find.text('مطفأ'), findsOneWidget);
    });

    testWidgets('a new campaign needs a picture, then is created and uploaded', (tester) async {
      final picture = createTestPicture('ad.jpg').path;
      final repo = await openNew(tester, picture);
      await tester.enterText(find.byKey(const Key('ad-title')), 'خصم الصيف');
      await tester.tap(find.byKey(const ValueKey('ad-place-HOME_TOP')));
      await tester.tap(find.byKey(const ValueKey('ad-target-type-NONE')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('ad-save')));
      await tester.tap(find.byKey(const Key('ad-save')));
      await tester.pump();
      expect(find.text('اختر صورة للإعلان.'), findsOneWidget);
      expect(repo.created, isEmpty);

      await tester.ensureVisible(find.byKey(const Key('ad-image')));
      await tester.tap(find.byKey(const Key('ad-image')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('image-preview-confirm')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('ad-save')));
      await tester.tap(find.byKey(const Key('ad-save')));
      await tester.pumpAndSettle();
      expect(repo.created.single.title, 'خصم الصيف');
      expect(repo.created.single.places, {AdPlace.homeTop});
      expect(repo.created.single.target, AdTarget.none);
      expect(repo.uploaded, [('new', picture)]);
      expect(find.byType(AdCampaignEditorScreen), findsNothing);
    });

    testWidgets('a partner ad cannot be saved without its partner', (tester) async {
      final picture = createTestPicture('ad.jpg').path;
      await openNew(tester, picture);
      await tester.tap(find.byKey(const Key('ad-image')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('image-preview-confirm')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('ad-title')), 'شريك');
      await tester.tap(find.byKey(const ValueKey('ad-place-STORE_TOP')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('ad-save')));
      await tester.tap(find.byKey(const Key('ad-save')));
      await tester.pump();
      expect(find.text('اختر الشريك.'), findsOneWidget);
    });
  });
}
