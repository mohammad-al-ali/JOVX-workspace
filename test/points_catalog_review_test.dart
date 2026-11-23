import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'points_visual_v01763_test.dart' show FakePointsRepository, fixture;

class PendingRedemption extends FakePointsRepository {
  final result = Completer<Map<String, dynamic>>();
  PendingRedemption() : super(fixture(balance: 400));
  @override
  Future<Map<String, dynamic>> redeemStoreProduct({required String productCode, int qty = 1}) {
    redemptions++;
    return result.future;
  }
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('IBMPlexSansArabic')
      ..addFont(Future.value(ByteData.sublistView(await File('assets/fonts/IBMPlexSansArabic-Regular.ttf').readAsBytes())));
    await loader.load();
  });
  Future<void> mount(WidgetTester tester, FakePointsRepository repo,
      {double width = 390, double scale = 1, GlobalKey? boundary}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: JovxPremiumTheme.light, builder: (context, child) => Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    ), home: RepaintBoundary(key: boundary, child: PointsScreen(repository: repo))));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('redeem-voucher')), 200,
      scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  for (final (width, scale) in [(320.0, 1.0), (390.0, 1.0), (320.0, 1.6)]) {
    testWidgets('points product card fits $width at scale $scale', (tester) async {
      final boundary = GlobalKey();
      await mount(tester, FakePointsRepository(fixture()), width: width, scale: scale, boundary: boundary);
      expect(find.text('200 نقطة'), findsOneWidget);
      expect(find.text('بالنقاط'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('redeem-voucher'))).onPressed, isNull);
      expect(tester.takeException(), isNull);
      if (width == 390) await tester.runAsync(() async {
        final image = await (boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('build/qa').create(recursive: true);
        await File('build/qa/points-catalog-review.png').writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }

  testWidgets('confirmation opened before an account change cannot redeem', (tester) async {
    final repo = FakePointsRepository(fixture(balance: 400));
    await mount(tester, repo);
    await tester.tap(find.byKey(const Key('redeem-voucher')));
    await tester.pumpAndSettle();
    SessionManager.instance.clearMember();
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(repo.redemptions, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('old redemption completion cannot show success in a different account', (tester) async {
    final repo = PendingRedemption();
    await mount(tester, repo);
    await tester.tap(find.byKey(const Key('redeem-voucher')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد'));
    await tester.pump();
    expect(repo.redemptions, 1);
    SessionManager.instance.clearMember();
    await tester.pumpAndSettle();
    repo.result.complete({'order_number': 'OLD-ACCOUNT'});
    await tester.pumpAndSettle();
    expect(find.textContaining('OLD-ACCOUNT'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
