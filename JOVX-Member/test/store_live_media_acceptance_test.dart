import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/network/jovx_http_clients.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/storage/jovx_disk_image_cache.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_cached_network_image.dart';
import 'package:jovx_flutter_clean/features/store/data/store_local_storage.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_models.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_widgets.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_controller.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_product_screen.dart';

void main() {
  final row = jsonDecode(File('test/fixtures/farhan_catalog_live_20260912.json').readAsStringSync()) as Map<String, dynamic>;
  final jpeg = File('test/fixtures/farhan_live.jpg').readAsBytesSync();
  final requests = <String>[];
  var mode = 'valid';
  final client = MockClient((request) async {
    requests.add(request.url.toString());
    final transformed = request.url.path.contains('/render/image/');
    if (mode == 'offline' || request.url.path.endsWith('/missing-thumb.jpg')) {
      return http.Response('not found', 404);
    }
    if (mode == 'corrupt' || (mode == 'bad-transform' && transformed)) {
      return http.Response.bytes(List.filled(200, 42), 200, headers: {'content-type': 'image/jpeg'});
    }
    return http.Response.bytes(jpeg, 200, headers: {'content-type': 'image/jpeg'});
  });

  setUpAll(() async {
    // The shared media client is lazy. Bind it before any cache request in this isolate.
    http.runWithClient(() => JovxHttpClients.media, () => client);
    // Widget tests use the square-only Ahem font by default. Load the CI
    // runner's Arabic-capable font for readable rendered acceptance evidence.
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (await font.exists()) {
      final loader = FontLoader('JovxQaArabic')
        ..addFont(Future.value(ByteData.sublistView(await font.readAsBytes())));
      await loader.load();
    }
  });

  Future<void> finish(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
      final decoded = tester.widgetList<RawImage>(find.byType(RawImage)).any((image) => image.image != null);
      if (decoded || find.byKey(const Key('media-error')).evaluate().isNotEmpty) break;
    }
    // Drain the cache cleanup timer, then allow its asynchronous file work to finish.
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
  }

  Widget media(String url, {String? fallback}) => MaterialApp(home: Scaffold(body: Center(
    child: JovxCachedNetworkImage(
      url: url, fallbackUrl: fallback, networkWidth: 520, cacheWidth: 480,
      width: 240, height: 240,
      placeholderBuilder: () => const Text('loading', key: Key('media-loading')),
      errorBuilder: () => const Text('failed', key: Key('media-error')),
    ),
  )));

  test('unaltered captured catalog and empty aliases retain current image after persistent round trip', () async {
    SharedPreferences.setMockInitialValues({});
    for (final input in [row, {...row, 'primaryImage': '', 'primaryThumb': ''}]) {
      final product = StoreProduct.fromJson(input);
      expect(product.price, 240000);
      expect(product.memberPrice, 204000);
      expect(product.memberSaving, 36000);
      expect(product.primaryImage, row['primaryImage']);
      final storage = StoreLocalStorage();
      expect(await storage.saveCatalog([product]), isTrue);
      final restored = (await StoreLocalStorage().loadCatalog())!.products.single;
      expect(restored.primaryImage, row['primaryImage']);
      expect(restored.primaryThumb, row['primaryThumb']);
      expect(restored.memberSaving, 36000);
    }
  });

  testWidgets('actual Farhan JPEG decodes in product card and is reused from disk after reopening', (tester) async {
    mode = 'valid';
    requests.clear();
    final product = StoreProduct.fromJson(row);
    await tester.runAsync(() => JovxDiskImageCache.evict(product.primaryImage, networkWidth: 520));
    final boundary = GlobalKey();
    await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'JovxQaArabic'), home: Scaffold(body: RepaintBoundary(key: boundary,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        StoreProductImage(product: product, width: 280, height: 280),
        Text(product.name), Text(storeMoney(product.price)),
        Text(storeMoney(product.memberPrice!)), Text(storeMoney(product.memberSaving)),
      ]),
    ))));
    await finish(tester);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(find.text('240,000 ل.س'), findsOneWidget);
    expect(find.text('204,000 ل.س'), findsOneWidget);
    expect(find.text('36,000 ل.س'), findsOneWidget);
    await tester.runAsync(() async {
      final image = await (boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('build/qa').create(recursive: true);
      await File('build/qa/farhan-member-card.png').writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
    });
    await tester.pumpWidget(const SizedBox());
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    mode = 'offline';
    requests.clear();
    await tester.pumpWidget(media(product.primaryImage));
    await finish(tester);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(requests, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('corrupt transformed bytes recover by downloading original once', (tester) async {
    mode = 'bad-transform';
    requests.clear();
    final url = '${row['primaryImage']}?qa=bad-transform';
    await tester.runAsync(() => JovxDiskImageCache.evict(url, networkWidth: 520));
    await tester.pumpWidget(media(url));
    await finish(tester);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(requests.length, 2);
    expect(requests.first, contains('/render/image/'));
    expect(requests.last, url);
    expect(find.byKey(const Key('media-error')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('actual details screen decodes captured Farhan image', (tester) async {
    mode = 'valid';
    await tester.binding.setSurfaceSize(const Size(430, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = JovxController();
    final store = JovxStoreController(app: app)
      ..products = [StoreProduct.fromJson(row)]
      ..loadingCatalog = false;
    await tester.pumpWidget(MaterialApp(home: StoreProductScreen(
      store: store, productCode: row['id'] as String, onRequireLogin: () async {},
    )));
    await finish(tester);
    expect(find.text('مكسرات مشكلة – 1 كغ'), findsWidgets);
    expect(tester.widgetList<RawImage>(find.byType(RawImage)).any((image) => image.image != null), isTrue);
    expect(find.byIcon(Icons.broken_image_outlined), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    app.dispose();
  });

  testWidgets('unavailable thumbnail falls back to canonical image', (tester) async {
    mode = 'valid';
    requests.clear();
    final original = '${row['primaryImage']}?qa=thumbnail-fallback';
    final thumb = Uri.parse(original).replace(path: '/missing-thumb.jpg').toString();
    await tester.runAsync(() => JovxDiskImageCache.evict(original, networkWidth: 520));
    await tester.pumpWidget(media(thumb, fallback: original));
    await finish(tester);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(requests.first, thumb);
    expect(requests.length, 2);
  });

  testWidgets('persistently invalid bytes terminate with an error and evict disk entry', (tester) async {
    mode = 'corrupt';
    requests.clear();
    final url = '${row['primaryImage']}?qa=invalid-original';
    await tester.runAsync(() => JovxDiskImageCache.evict(url, networkWidth: 520));
    await tester.pumpWidget(media(url));
    await finish(tester);
    expect(find.byKey(const Key('media-error')), findsOneWidget);
    expect(find.byKey(const Key('media-loading')), findsNothing);
    expect(requests.length, 2);
    expect(JovxDiskImageCache.peek(url, networkWidth: 520), isNull);
    expect(tester.takeException(), isNull);
  });
}
