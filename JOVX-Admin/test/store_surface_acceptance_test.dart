import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/store/store_admin_screen.dart';
import 'package:jovx_admin_flutter/features/store/store_product_review_screen.dart';
import 'package:jovx_admin_flutter/features/store/store_product_summary.dart';
import 'package:jovx_admin_flutter/features/store/jovx_product_editor_screen.dart';
import 'package:jovx_admin_flutter/features/partners/partner_store_admin_screen.dart';
import 'support/image_http_client.dart';

void main() {
  final jpeg = File('test/fixtures/farhan_live.jpg').readAsBytesSync();
  setUpAll(() async {
    // Ahem cannot render Arabic; this font is used only by CI screenshots.
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (await font.exists()) {
      final loader = FontLoader('JovxQaArabic')
        ..addFont(Future.value(ByteData.sublistView(await font.readAsBytes())));
      await loader.load();
    }
  });
  void imageTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      debugNetworkImageHttpClientProvider = () => ImageHttpClient(jpeg);
      await tester.binding.setSurfaceSize(const Size(430, 1100));
      try {
        await body(tester);
      } finally {
        debugNetworkImageHttpClientProvider = null;
        await tester.binding.setSurfaceSize(null);
      }
    });
  }
  final catalog = jsonDecode(File('test/fixtures/farhan_catalog_live_20260912.json').readAsStringSync()) as Map<String, dynamic>;
  final product = <String, dynamic>{
    'id': catalog['backend_id'], 'name': catalog['name'],
    'seller_id': 'cc2cb1a0-b4b3-4f40-a57f-1bd6bf2ee4a9',
    'seller_name': catalog['seller'], 'seller_type': 'partner',
    'category': catalog['category'], 'description': catalog['description'],
    'list_price_syp': catalog['price'], 'member_price_syp': catalog['memberPrice'],
    'stock_qty': catalog['stock'], 'status': catalog['status'],
    'fulfillment': catalog['fulfillment'], 'review_state': 'approved',
    'primary_image': catalog['primaryImage'], 'primary_thumb': '',
    'images': catalog['images'],
  };
  final repository = _StoreRepository(product);

  imageTest('review screen decodes actual captured JPEG and renders three correct prices', (tester) async {
    final boundary = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: boundary, child: MaterialApp(theme: ThemeData(fontFamily: 'JovxQaArabic'), home: StoreProductReviewScreen(product: product))));
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      if (tester.widgetList<RawImage>(find.byType(RawImage)).any((image) => image.image != null)) break;
    }
    expect(tester.widgetList<RawImage>(find.byType(RawImage)).any((image) => image.image != null), isTrue);
    expect(find.text('240,000 ل.س'), findsOneWidget);
    expect(find.text('204,000 ل.س'), findsOneWidget);
    expect(find.text('36,000 ل.س'), findsOneWidget);
    await tester.runAsync(() async {
      final image = await (boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('build/qa').create(recursive: true);
      await File('build/qa/farhan-admin-review.png').writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
    });
    expect(tester.takeException(), isNull);
  });

  imageTest('catalog opens partner product for review and shows full SYP prices', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoreAdminScreen(repository: repository, role: 'super_admin'))));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(product['name'] as String), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('عام 240,000 ل.س'), findsOneWidget);
    expect(find.text('عضو 204,000 ل.س'), findsOneWidget);
    expect(find.text('التوفير 36,000 ل.س'), findsOneWidget);
    expect(find.byType(StoreProductThumbnail), findsWidgets);
    await tester.tap(find.text(product['name'] as String));
    await tester.pumpAndSettle();
    expect(find.byType(StoreProductReviewScreen), findsOneWidget);
    expect(find.byType(JovxProductEditorScreen), findsNothing);
    expect(find.text('240,000 ل.س'), findsOneWidget);
    expect(find.text('204,000 ل.س'), findsOneWidget);
    expect(find.text('36,000 ل.س'), findsOneWidget);
  });

  imageTest('review queue uses whole SYP and exposes product review', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoreAdminScreen(repository: repository, role: 'super_admin', initialTabIndex: 1))));
    await tester.pumpAndSettle();
    expect(find.text('عام 240,000 ل.س'), findsOneWidget);
    expect(find.text('عضو 204,000 ل.س'), findsOneWidget);
    expect(find.text('التوفير 36,000 ل.س'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('عرض المنتج'));
    await tester.tap(find.byTooltip('عرض المنتج'));
    await tester.pumpAndSettle();
    expect(find.byType(StoreProductReviewScreen), findsOneWidget);
  });

  imageTest('partner store list opens published product without changing ownership', (tester) async {
    await tester.pumpWidget(MaterialApp(home: PartnerStoreAdminScreen(repository: repository, partner: {
      'id': '51be2a8c-6f63-47c4-90c3-73bd5893aa6b', 'name': 'محمصة فرحان',
    })));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('عام 240,000 ل.س').last, 300);
    expect(find.text('عضو 204,000 ل.س'), findsWidgets);
    expect(find.text('التوفير 36,000 ل.س'), findsWidgets);
    await tester.tap(find.text(product['name'] as String).last);
    await tester.pumpAndSettle();
    expect(find.byType(StoreProductReviewScreen), findsOneWidget);
    expect(find.byType(JovxProductEditorScreen), findsNothing);
  });

  imageTest('internal store editor keeps product prices in whole SYP fields', (tester) async {
    await tester.pumpWidget(MaterialApp(home: JovxProductEditorScreen(
      repository: repository, sellerId: 'internal-test-contract', initialProduct: {...product, 'images': []},
    )));
    await tester.pumpAndSettle();
    final values = tester.widgetList<TextField>(find.byType(TextField)).map((field) => field.controller?.text).toList();
    expect(values, contains('240000'));
    expect(values, contains('204000'));
    expect(values, isNot(contains('2400')));
  });
}

class _StoreRepository implements AdminRepository {
  final Map<String, dynamic> product;
  _StoreRepository(this.product);

  @override
  Future<Map<String, dynamic>> store({String section = 'all'}) async => {
    'products': [product], 'orders': [],
    'sellers': [{
      'id': product['seller_id'], 'partner_id': '51be2a8c-6f63-47c4-90c3-73bd5893aa6b',
      'seller_type': 'partner', 'name': 'محمصة فرحان', 'status': 'active',
    }],
  };

  @override
  Future<Map<String, dynamic>> productReview() async => {'pending': [product], 'rejected': [], 'history': []};

  @override
  Future<Map<String, dynamic>> inventory({String section = 'all'}) async => {'products': []};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
