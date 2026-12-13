import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_repository.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_screen.dart';

class FakeRenewalRepository extends RenewalRepository {
  int calls = 0;
  Map<String, dynamic>? lastQuote;
  Map<String, dynamic> response = {
    'membership_id': 'fixture-member', 'expires_at': '2026-11-15T10:00:00Z',
    'price_syp': 190000, 'preview_expires_at': '2027-05-15T10:00:00Z',
    'can_request': true, 'request': null,
  };
  /// The staff WhatsApp number administration set; null hides the button.
  String? contact = '+963944123456';
  @override
  Future<String?> renewalContact() async => contact;
  @override
  Future<Map<String, dynamic>> status() async => response;
  @override
  Future<Map<String, dynamic>> request(Map<String, dynamic> quote) async {
    calls++; lastQuote = quote;
    return {'request': {'status': 'pending', 'price_syp': 190000}};
  }
}
void main() {
  setUpAll(() async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (await font.exists()) {
      final loader = FontLoader('JovxQaArabic')..addFont(Future.value(ByteData.sublistView(await font.readAsBytes())));
      await loader.load();
    }
  });
  testWidgets('request needs confirmation, submits displayed quote once and shows pending', (tester) async {
    tester.view.physicalSize = const Size(430, 940);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeRenewalRepository();
    final controller = JovxController();
    final boundary = GlobalKey();
    await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'JovxQaArabic', colorSchemeSeed: const Color(0xFF0F3D32)),
      home: Directionality(textDirection: TextDirection.rtl, child: RepaintBoundary(key: boundary,
        child: RenewalScreen(controller: controller, repository: repo, openWhatsApp: (_) async => true)))));
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
    expect(find.text('ستة أشهر إضافية'), findsOneWidget);
    await tester.tap(find.text('طلب تجديد العضوية'));
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(repo.calls, 1);
    expect(repo.lastQuote?['expires_at'], '2026-11-15T10:00:00Z');
    expect(find.text('طلبك بانتظار التحصيل واعتماد الإدارة'), findsOneWidget);
    expect(find.text('طلب تجديد العضوية'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
    final image = await (boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('build/qa').create(recursive: true);
      await File('build/qa/member-membership-renewal.png').writeAsBytes(png!.buffer.asUint8List());
    image.dispose();
    });
    await tester.pumpWidget(const SizedBox()); controller.dispose();
  });
  testWidgets('unavailable renewal has support but no submit button', (tester) async {
    final repo = FakeRenewalRepository();repo.response = {...repo.response, 'can_request': false};
    final controller = JovxController();
    await tester.pumpWidget(MaterialApp(home: RenewalScreen(controller: controller, repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('طلب تجديد العضوية'), findsNothing);
    expect(find.text('التواصل مع خدمة العملاء'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());controller.dispose();
  });
}
