import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_cached_network_image.dart';

Widget _host(String url, {String? fallbackUrl}) => MaterialApp(
  home: JovxCachedNetworkImage(
    url: url,
    fallbackUrl: fallbackUrl,
    useDiskCache: false,
    errorBuilder: () => const Text('broken'),
  ),
);

String _shownUrl(WidgetTester t) =>
    (t.widget<Image>(find.byType(Image)).image as NetworkImage).url;

void main() {
  testWidgets('without a disk cache the image comes from the network', (
    t,
  ) async {
    await t.pumpWidget(_host('https://example.test/a.png'));
    expect(_shownUrl(t), 'https://example.test/a.png');
    expect(t.takeException(), isNull);
  });

  testWidgets('an empty address uses the fallback address', (t) async {
    await t.pumpWidget(_host('', fallbackUrl: 'https://example.test/b.png'));
    expect(_shownUrl(t), 'https://example.test/b.png');
  });

  testWidgets('no address at all shows the error widget', (t) async {
    await t.pumpWidget(_host(''));
    expect(find.text('broken'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
