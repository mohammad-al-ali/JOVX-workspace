import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/data/api_sponsored_ads_admin_repository.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/domain/ad_image_spec.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/domain/sponsored_ads_admin.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/ad_campaign_editor_controller.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/ad_campaign_editor_screen.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/ad_crop_geometry.dart';
import 'package:jovx_admin_flutter/features/sponsored_ads/presentation/ad_image_strings.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

final _now = DateTime(2026, 12, 12, 10);

AdCampaign _campaign({String image = '', List<AdPlace>? places}) => AdCampaign(
  id: 'c1',
  title: 'حملة',
  imageUrl: image,
  places: places ?? const [AdPlace.homeTop],
  startsAt: DateTime.utc(2026, 12, 1),
  endsAt: DateTime.utc(2026, 12, 30),
);

class _Repo implements SponsoredAdsAdminRepository {
  _Repo({this.uploadFailure});
  AdAdminFailure? uploadFailure;
  final calls = <String>[];
  final progress = <double>[];

  @override
  Future<AdCampaign> create(AdCampaignDraft draft, {required String requestId}) async {
    calls.add('create');
    return _campaign();
  }

  @override
  Future<AdCampaign> update(String campaignId, AdCampaignDraft draft) async {
    calls.add('update');
    return _campaign();
  }

  @override
  Future<AdCampaign> uploadImage(
    String campaignId,
    String filePath, {
    void Function(double progress)? onProgress,
  }) async {
    calls.add('upload');
    onProgress?.call(0.5);
    progress.add(0.5);
    final failure = uploadFailure;
    if (failure != null) throw AdAdminException(failure);
    return _campaign(image: 'http://api/new.jpg');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

AdCampaignEditorController _controller(
  _Repo repo, {
  AdCampaign? campaign,
  int? length = 1000,
}) => AdCampaignEditorController(
  repo,
  campaign: campaign,
  clock: () => _now,
  fileLength: (_) => length,
)
  ..title = 'عرض'
  ..places = {AdPlace.homeTop}
  ..target = AdTarget.none;

class _Drain implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Uint8List body = Uint8List(0);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    final out = BytesBuilder();
    if (stream != null) {
      await for (final chunk in stream) {
        out.add(chunk);
      }
    }
    body = out.takeBytes();
    return ResponseBody.fromString(
      jsonEncode({
        'id': 'c1',
        'title': 't',
        'imageUrl': '/img/c1.jpg',
        'destinationType': 'NONE',
        'placements': ['HOME_TOP'],
        'startsAt': '2026-12-01T00:00:00Z',
        'endsAt': '2026-12-30T00:00:00Z',
        'priority': 50,
        'status': 'ACTIVE',
        'inForce': true,
        'createdBy': 'admin',
        'createdAt': '2026-12-01T00:00:00Z',
        'updatedAt': '2026-12-01T00:00:00Z',
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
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

void main() {
  group('AdImageSpec', () {
    test('every place uses the member banner ratio 16:7 and the server limits', () {
      for (final place in AdPlace.values) {
        expect(AdImageSpec.ratioOf(place), closeTo(16 / 7, 1e-9));
      }
      expect(AdImageSpec.maxBytes, 2 * 1024 * 1024);
      expect(AdImageSpec.outputWidth, 1200);
      expect(AdImageSpec.outputHeight, 525);
      expect(AdImageSpec.ratioLabel, '16:7');
    });
  });

  group('AdCropGeometry', () {
    const frame = Size(320, 140);

    test('starts centred and covers the frame', () {
      final g = AdCropGeometry.initial(imageWidth: 1000, imageHeight: 1000, viewport: frame);
      expect(g.displayed.width, 320);
      expect(g.displayed.height, 320);
      expect(g.offset, const Offset(0, -90));
      final rect = g.sourceRect;
      expect(rect.width, closeTo(1000, 1e-6));
      expect(rect.height, closeTo(437.5, 1e-6));
      expect(rect.width / rect.height, closeTo(frame.width / frame.height, 1e-6));
    });

    test('never lets the picture leave a gap and keeps the ratio when zoomed', () {
      var g = AdCropGeometry.initial(imageWidth: 2000, imageHeight: 800, viewport: frame);
      g = g.zoomedTo(3).panned(const Offset(5000, 5000));
      expect(g.offset, const Offset(0, 0));
      final rect = g.sourceRect;
      expect(rect.left, 0);
      expect(rect.top, 0);
      expect(rect.width / rect.height, closeTo(frame.width / frame.height, 1e-6));
      g = g.panned(const Offset(-99999, -99999));
      expect(g.sourceRect.right, closeTo(2000, 1e-6));
      expect(g.sourceRect.bottom, closeTo(800, 1e-6));
    });

    test('zoom is limited to 1..maxZoom', () {
      final g = AdCropGeometry.initial(imageWidth: 1000, imageHeight: 500, viewport: frame);
      expect(g.zoomedTo(99).zoom, AdCropGeometry.maxZoom);
      expect(g.zoomedTo(0.2).zoom, 1);
    });
  });

  group('AdCampaignEditorController image', () {
    test('a file over 2 MB or an empty one is refused with a clear text', () async {
      final big = _controller(_Repo(), length: AdImageSpec.maxBytes + 1);
      expect(await big.attachImage('/x.jpg'), isFalse);
      expect(big.imagePath, '');
      expect(big.error, contains('2 ميغا'));

      final empty = _controller(_Repo(), length: 0);
      expect(await empty.attachImage('/x.jpg'), isFalse);
      expect(empty.error, contains('تعذرت قراءة الصورة'));

      final ok = _controller(_Repo());
      expect(await ok.attachImage('/x.jpg', source: '/src.jpg'), isTrue);
      expect(ok.imagePath, '/x.jpg');
      expect(ok.imageSource, '/src.jpg');
    });

    test('discarding the picked file brings back the saved picture', () async {
      final c = _controller(_Repo(), campaign: _campaign(image: 'http://api/old.jpg'));
      await c.attachImage('/x.jpg');
      expect(c.hasPickedImage, isTrue);
      c.discardPickedImage();
      expect(c.hasPickedImage, isFalse);
      expect(c.savedImageUrl, 'http://api/old.jpg');
      expect(c.hasImage, isTrue);
    });

    test('a save creates, then uploads with progress, and clears the file', () async {
      final repo = _Repo();
      final c = _controller(repo);
      await c.attachImage('/x.jpg');
      expect(await c.save(), isTrue);
      expect(repo.calls, ['create', 'upload']);
      expect(repo.progress, [0.5]);
      expect(c.imagePath, '');
      expect(c.savedImageUrl, 'http://api/new.jpg');
      expect(c.uploadProgress, isNull);
      expect(c.busy, isFalse);
    });

    test('a failed upload keeps the campaign and the file, and a retry only uploads again', () async {
      final repo = _Repo(uploadFailure: AdAdminFailure.imageTooLarge);
      final c = _controller(repo);
      await c.attachImage('/x.jpg');
      expect(await c.save(), isFalse);
      expect(c.campaign, isNotNull);
      expect(c.imagePath, '/x.jpg');
      expect(c.error, startsWith('حُفظت بيانات الحملة، لكن الصورة لم تُرفع'));
      expect(c.error, contains('2 ميغا'));
      expect(c.busy, isFalse);

      repo
        ..uploadFailure = null
        ..calls.clear();
      expect(await c.save(), isTrue);
      expect(repo.calls, ['update', 'upload']);
    });

    test('a failed create reports the plain reason and keeps the file', () async {
      final repo = _Repo();
      final c = _controller(repo)..title = '';
      await c.attachImage('/x.jpg');
      expect(await c.save(), isFalse);
      expect(repo.calls, isEmpty);
      expect(c.imagePath, '/x.jpg');
    });
  });

  group('ApiSponsoredAdsAdminRepository.uploadImage', () {
    test('PUTs multipart part "file" and reports progress up to 1', () async {
      final dir = await Directory.systemTemp.createTemp('adimg');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/ad.jpg')..writeAsBytesSync(List.filled(5000, 7));
      final adapter = _Drain();
      final dio = createJovxDio(baseUrl: 'http://api', tokens: _NoTokens())
        ..httpClientAdapter = adapter;
      final repo = ApiSponsoredAdsAdminRepository(JovxApi(dio), baseUrl: 'http://api');
      final seen = <double>[];
      final campaign = await repo.uploadImage('c1', file.path, onProgress: seen.add);

      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/admin/ads/campaigns/c1/image');
      expect(latin1.decode(adapter.body, allowInvalid: true), contains('name="file"'));
      expect(latin1.decode(adapter.body, allowInvalid: true), contains('filename="ad.jpg"'));
      expect(seen, isNotEmpty);
      expect(seen.last, 1.0);
      expect(campaign.imageUrl, 'http://api/img/c1.jpg');
    });
  });

  group('AdCampaignEditorScreen', () {
    Future<void> pump(
      WidgetTester tester,
      _Repo repo, {
      AdCampaign? campaign,
      Future<String?> Function()? pick,
    }) async {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: AdCampaignEditorScreen(
              repository: repo,
              campaign: campaign,
              clock: () => _now,
              pickImage: pick,
              cropImage: (_, source) async => '$source.cropped',
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('editing shows the current image and one preview per chosen place', (tester) async {
      await pump(
        tester,
        _Repo(),
        campaign: _campaign(
          image: 'http://localhost/none.jpg',
          places: const [AdPlace.homeTop, AdPlace.storeTop],
        ),
      );
      expect(find.byKey(const Key('ad-image-saved')), findsOneWidget);
      expect(find.text(AdImageStrings.savedBadge), findsOneWidget);
      expect(find.text(AdImageStrings.replace), findsOneWidget);
      expect(find.byKey(const ValueKey('ad-preview-HOME_TOP')), findsOneWidget);
      expect(find.byKey(const ValueKey('ad-preview-STORE_TOP')), findsOneWidget);
      expect(find.byKey(const ValueKey('ad-preview-PARTNERS_LIST')), findsNothing);
      expect(find.byKey(const Key('ad-image-discard')), findsNothing);
    });

    testWidgets('picking crops, marks the new image and can be discarded', (tester) async {
      await pump(tester, _Repo(), pick: () async => '/tmp/a.jpg');
      expect(find.text(AdImageStrings.pick), findsOneWidget);
      await tester.tap(find.byKey(const Key('ad-image-pick')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('ad-image-pending')), findsOneWidget);
      expect(find.byKey(const Key('ad-image-recrop')), findsOneWidget);
      expect(find.text(AdImageStrings.replace), findsOneWidget);

      await tester.tap(find.byKey(const Key('ad-image-discard')));
      await tester.pump();
      expect(find.byKey(const Key('ad-image-pending')), findsNothing);
      expect(find.text(AdImageStrings.pick), findsOneWidget);
    });

    testWidgets('the priority takes Arabic digits as Latin ones', (tester) async {
      await pump(tester, _Repo(), campaign: _campaign());
      await tester.enterText(find.byKey(const Key('ad-priority')), '٢٥');
      await tester.pump();
      expect(
        find.descendant(of: find.byKey(const Key('ad-priority')), matching: find.text('25')),
        findsOneWidget,
      );
    });

    testWidgets('the preview follows the title and tells when no place is chosen', (tester) async {
      await pump(tester, _Repo(), campaign: _campaign(places: const []));
      expect(find.byKey(const Key('ad-preview-none')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('ad-title')), 'خصم الصيف');
      await tester.ensureVisible(find.byKey(const ValueKey('ad-place-PARTNERS_LIST')));
      await tester.tap(find.byKey(const ValueKey('ad-place-PARTNERS_LIST')));
      await tester.pump();
      expect(find.byKey(const ValueKey('ad-preview-PARTNERS_LIST')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('ad-preview-PARTNERS_LIST')),
          matching: find.text('خصم الصيف'),
        ),
        findsOneWidget,
      );
    });
  });
}
