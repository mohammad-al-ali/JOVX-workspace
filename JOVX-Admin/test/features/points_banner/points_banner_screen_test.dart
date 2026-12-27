import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_image_upload/testing.dart';
import 'package:jovx_admin_flutter/features/points_banner/domain/points_banner.dart';
import 'package:jovx_admin_flutter/features/points_banner/presentation/points_banner_controller.dart';
import 'package:jovx_admin_flutter/features/points_banner/presentation/points_banner_providers.dart';
import 'package:jovx_admin_flutter/features/points_banner/presentation/points_banner_screen.dart';
import 'package:jovx_admin_flutter/features/points_banner/presentation/points_banner_strings.dart';

class _Repo implements PointsBannerRepository {
  _Repo({
    this.banner,
    this.readFailure,
    this.saveFailure,
    this.imageFailure,
  });

  PointsBanner? banner;
  PointsBannerFailure? readFailure;
  PointsBannerFailure? saveFailure;
  PointsBannerFailure? imageFailure;
  int saves = 0;
  PointsBannerAudience? savedAudience;
  final uploads = <String>[];
  int removals = 0;

  static PointsBanner make({
    String title = '',
    String text = '',
    String? image,
    bool enabled = false,
    PointsBannerAudience? audience = PointsBannerAudience.everyone,
  }) => PointsBanner(
    title: title,
    text: text,
    imageUrl: image,
    enabled: enabled,
    audience: audience,
    visible: enabled && title.isNotEmpty && text.isNotEmpty,
    updatedAt: DateTime.utc(2026, 12, 20),
  );

  @override
  Future<PointsBanner> read() async {
    if (readFailure != null) throw PointsBannerException(readFailure!);
    return banner ?? make();
  }

  @override
  Future<PointsBanner> save({
    required String title,
    required String text,
    required bool enabled,
    PointsBannerAudience? audience,
  }) async {
    saves++;
    savedAudience = audience;
    if (saveFailure != null) throw PointsBannerException(saveFailure!);
    return banner = make(
      title: title.trim(),
      text: text.trim(),
      enabled: enabled,
      audience: audience,
      image: banner?.imageUrl,
    );
  }

  @override
  Future<PointsBanner> uploadImage(String filePath) async {
    uploads.add(filePath);
    if (imageFailure != null) throw PointsBannerException(imageFailure!);
    final current = banner ?? make();
    return banner = make(
      title: current.title,
      text: current.text,
      enabled: current.enabled,
      image: 'http://api/banner.jpg',
    );
  }

  @override
  Future<PointsBanner> removeImage() async {
    removals++;
    final current = banner ?? make();
    return banner = make(
      title: current.title,
      text: current.text,
      enabled: current.enabled,
    );
  }
}

Future<void> _open(
  WidgetTester tester,
  _Repo repo, {
  Future<String?> Function()? pick,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [pointsBannerRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(home: PointsBannerScreen(pickImage: pick)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('controller', () {
    test('an enabled banner with an empty text is refused without a request',
        () async {
      final repo = _Repo();
      final c = PointsBannerController(repo);
      await c.load();
      c.setEnabled(true);
      c.setTitle('عنوان');
      expect(await c.save(), PointsBannerFailure.invalidBanner);
      expect(repo.saves, 0);
    });

    test('a refused save keeps the typed draft', () async {
      final repo = _Repo(saveFailure: PointsBannerFailure.invalidTitle);
      final c = PointsBannerController(repo);
      await c.load();
      c.setTitle('عنوان');
      c.setText('نص');
      expect(await c.save(), PointsBannerFailure.invalidTitle);
      expect(c.title, 'عنوان');
      expect(c.text, 'نص');
      expect(c.dirty, isTrue);
    });

    test('a picture action keeps the typed draft', () async {
      final repo = _Repo();
      final c = PointsBannerController(repo);
      await c.load();
      c.setTitle('عنوان');
      expect(await c.uploadImage('/tmp/a.jpg'), isNull);
      expect(c.title, 'عنوان');
      expect(c.banner!.hasImage, isTrue);
    });

    test('a failed first read is reported and can be retried', () async {
      final repo = _Repo(readFailure: PointsBannerFailure.network);
      final c = PointsBannerController(repo);
      await c.load();
      expect(c.failed, isTrue);
      repo.readFailure = null;
      await c.load();
      expect(c.failed, isFalse);
      expect(c.banner, isNotNull);
    });
  });

  group('screen', () {
    testWidgets('loads the banner into the fields and the preview', (
      tester,
    ) async {
      await _open(
        tester,
        _Repo(banner: _Repo.make(title: 'عرض', text: 'خصم', enabled: true)),
      );
      expect(
        tester.widget<TextField>(find.byKey(const Key('points-banner-title')))
            .controller!
            .text,
        'عرض',
      );
      expect(find.text(PointsBannerStrings.statusVisible(PointsBannerAudience.everyone)), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('points-banner-preview-title')))
            .data,
        'عرض',
      );
    });

    testWidgets('preview follows typing and says when it will not show', (
      tester,
    ) async {
      await _open(tester, _Repo());
      await tester.enterText(
        find.byKey(const Key('points-banner-title')),
        'جديد',
      );
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('points-banner-preview-title')))
            .data,
        'جديد',
      );
      expect(find.text(PointsBannerStrings.previewHidden), findsOneWidget);
      await tester.tap(find.byKey(const Key('points-banner-enabled')));
      await tester.enterText(
        find.byKey(const Key('points-banner-text')),
        'نص',
      );
      await tester.pump();
      expect(find.text(PointsBannerStrings.previewVisible(PointsBannerAudience.everyone)), findsOneWidget);
    });

    testWidgets('fields cap at 60 and 140 characters', (tester) async {
      await _open(tester, _Repo());
      await tester.enterText(
        find.byKey(const Key('points-banner-title')),
        'ا' * 80,
      );
      await tester.enterText(
        find.byKey(const Key('points-banner-text')),
        'ب' * 200,
      );
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byKey(const Key('points-banner-title')))
            .controller!
            .text
            .length,
        60,
      );
      expect(
        tester.widget<TextField>(find.byKey(const Key('points-banner-text')))
            .controller!
            .text
            .length,
        140,
      );
    });

    testWidgets('saving an enabled empty banner shows the refusal', (
      tester,
    ) async {
      final repo = _Repo();
      await _open(tester, repo);
      await tester.tap(find.byKey(const Key('points-banner-enabled')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('points-banner-save')));
      await tester.pump();
      expect(find.text(PointsBannerStrings.emptyWhileEnabled), findsOneWidget);
      expect(repo.saves, 0);
    });

    testWidgets('saves and confirms', (tester) async {
      final repo = _Repo();
      await _open(tester, repo);
      await tester.enterText(
        find.byKey(const Key('points-banner-title')),
        'عنوان',
      );
      await tester.enterText(find.byKey(const Key('points-banner-text')), 'نص');
      await tester.tap(find.byKey(const Key('points-banner-enabled')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('points-banner-save')));
      await tester.pumpAndSettle();
      expect(repo.saves, 1);
      expect(find.text(PointsBannerStrings.saved), findsOneWidget);
      expect(find.text(PointsBannerStrings.statusVisible(PointsBannerAudience.everyone)), findsOneWidget);
    });

    testWidgets('the chosen audience is saved and named in the status', (
      tester,
    ) async {
      final repo = _Repo(
        banner: _Repo.make(title: 'عنوان', text: 'نص', enabled: true),
      );
      await _open(tester, repo);
      await tester.tap(find.byKey(const Key('points-banner-audience-family')));
      await tester.pump();
      expect(
        find.text(
          PointsBannerStrings.previewVisible(PointsBannerAudience.family),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('points-banner-save')));
      await tester.pumpAndSettle();
      expect(repo.savedAudience, PointsBannerAudience.family);
      expect(
        find.text(
          PointsBannerStrings.statusVisible(PointsBannerAudience.family),
        ),
        findsOneWidget,
      );
    });

    testWidgets('no audience choice while the server does not know it', (
      tester,
    ) async {
      await _open(tester, _Repo(banner: _Repo.make(audience: null)));
      expect(find.text(PointsBannerStrings.audienceTitle), findsNothing);
      expect(find.byKey(const Key('points-banner-save')), findsOneWidget);
    });

    testWidgets('a forbidden save shows the permission message', (
      tester,
    ) async {
      await _open(tester, _Repo(saveFailure: PointsBannerFailure.forbidden));
      await tester.tap(find.byKey(const Key('points-banner-save')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          PointsBannerStrings.failureText(PointsBannerFailure.forbidden),
        ),
        findsOneWidget,
      );
    });

    testWidgets('picks a picture, then removes it', (tester) async {
      final repo = _Repo();
      final picture = createTestPicture('p.png').path;
      await _open(tester, repo, pick: () async => picture);
      await tester.tap(find.byKey(const Key('points-banner-image-pick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('image-preview-confirm')));
      await tester.pumpAndSettle();
      expect(repo.uploads, [picture]);
      expect(find.byKey(const Key('points-banner-image-remove')), findsOneWidget);
      await tester.tap(find.byKey(const Key('points-banner-image-remove')));
      await tester.pumpAndSettle();
      expect(repo.removals, 1);
      expect(find.byKey(const Key('points-banner-image-remove')), findsNothing);
    });

    testWidgets('a too large picture shows its message', (tester) async {
      final picture = createTestPicture('p.png').path;
      await _open(
        tester,
        _Repo(imageFailure: PointsBannerFailure.imageTooLarge),
        pick: () async => picture,
      );
      await tester.tap(find.byKey(const Key('points-banner-image-pick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('image-preview-confirm')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          PointsBannerStrings.failureText(PointsBannerFailure.imageTooLarge),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a failed read offers a retry; forbidden does not', (
      tester,
    ) async {
      final repo = _Repo(readFailure: PointsBannerFailure.unknown);
      await _open(tester, repo);
      expect(find.byKey(const Key('points-banner-load-failed')), findsOneWidget);
      repo.readFailure = null;
      await tester.tap(find.byKey(const Key('points-banner-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('points-banner-save')), findsOneWidget);

      await _open(tester, _Repo(readFailure: PointsBannerFailure.forbidden));
      expect(find.byKey(const Key('points-banner-retry')), findsNothing);
      expect(
        find.text(
          PointsBannerStrings.failureText(PointsBannerFailure.forbidden),
        ),
        findsOneWidget,
      );
    });
  });
}
