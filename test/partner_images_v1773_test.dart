import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_product_image.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_visual.dart';
void main() {
  test('image sources include original and snake-case fallback without duplicates', () {
    final urls = partnerProductImageUrls({
      'primary_image': 'https://example.com/original.jpg',
      'primaryThumb': 'https://example.com/thumb.jpg',
      'images': [{'url': 'https://example.com/original.jpg'}, {'image_url': 'https://example.com/second.jpg'}, {'url': 'invalid'}],
    });
    expect(urls, ['https://example.com/original.jpg', 'https://example.com/second.jpg', 'https://example.com/thumb.jpg']);
  });
  testWidgets('metric labels fit narrow screens at large text scale', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(home: MediaQuery(
      data: const MediaQueryData(size: Size(320, 800), textScaler: TextScaler.linear(2)),
      child: const Scaffold(body: SingleChildScrollView(child: Padding(padding: EdgeInsets.all(16),
        child: PartnerMetricGrid(children: [
          PartnerMetricCard(label: 'بانتظار مراجعة الإدارة', value: '120', icon: Icons.inventory),
          PartnerMetricCard(label: 'مبيعات الشهر', value: '100,000 ل.س', icon: Icons.payments),
        ])))),
    )));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('بانتظار مراجعة الإدارة'), findsOneWidget);
  });
}
