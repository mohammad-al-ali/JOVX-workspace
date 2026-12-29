import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_flutter_clean/core/network/jovx_http_clients.dart';
import 'package:jovx_flutter_clean/core/storage/jovx_disk_image_cache.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_cached_network_image.dart';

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
    for (var i = 0; i < 300; i++) {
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

  testWidgets('actual Farhan JPEG decodes and is reused from disk after reopening', (tester) async {
    mode = 'valid';
    requests.clear();
    final url = row['primaryImage'] as String;
    await tester.runAsync(() => JovxDiskImageCache.evict(url, networkWidth: 520));
    await tester.pumpWidget(media(url));
    await finish(tester);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    await tester.pumpWidget(const SizedBox());
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    mode = 'offline';
    requests.clear();
    await tester.pumpWidget(media(url));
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
