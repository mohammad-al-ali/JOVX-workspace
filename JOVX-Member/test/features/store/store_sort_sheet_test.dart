import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/store/domain/store_catalog.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_modern_widgets.dart';

/// The Store's sort choices: «الكل» (the default), «الأعلى نقاطاً» and
/// «الأعلى خصماً», nothing else.
void main() {
  Future<void> open(
    WidgetTester tester, {
    StoreFilterState initial = const StoreFilterState(),
    double width = 390,
    double scale = 1,
    ValueChanged<StoreFilterState?>? onClosed,
  }) async {
    tester.view.physicalSize = Size(width, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
        home: Builder(
          builder: (context) => TextButton(
            key: const Key('open'),
            onPressed: () async {
              final result = await showStoreFilterSheet(context, initial: initial);
              onClosed?.call(result);
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
  }

  testWidgets('offers exactly all, highest points and biggest discount, in that order', (
    tester,
  ) async {
    await open(tester);

    final labels = ['الكل', 'الأعلى نقاطاً', 'الأعلى خصماً'];
    final tops = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
    expect(tops, [...tops]..sort(), reason: 'the three in order, top down');
    expect(find.text('الأقل سعرًا'), findsNothing);
    expect(find.text('حسب الاسم'), findsNothing);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_off), findsNWidgets(2));
    expect(StoreOrder.values, [
      StoreOrder.recommended,
      StoreOrder.highestPoints,
      StoreOrder.biggestDiscount,
    ]);
  });

  testWidgets('the default is all and the list is not narrowed by it', (tester) async {
    StoreFilterState? closed;
    await open(tester, onClosed: (v) => closed = v);

    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();

    expect(closed?.order, StoreOrder.recommended);
    expect(closed?.activeCount, 0);
    expect(const StoreQuery().order, StoreOrder.recommended);
    expect(const StoreQuery().narrowed, isFalse);
  });

  for (final (label, order) in [
    ('الأعلى نقاطاً', StoreOrder.highestPoints),
    ('الأعلى خصماً', StoreOrder.biggestDiscount),
  ]) {
    testWidgets('choosing «$label» returns it and counts as one filter', (tester) async {
      StoreFilterState? closed;
      await open(tester, onClosed: (v) => closed = v);

      await tester.tap(find.text(label));
      await tester.pump();
      await tester.tap(find.text('عرض النتائج'));
      await tester.pumpAndSettle();

      expect(closed?.order, order);
      expect(closed?.activeCount, 1);
    });
  }

  testWidgets('clearing all goes back to all', (tester) async {
    StoreFilterState? closed;
    await open(
      tester,
      initial: const StoreFilterState(order: StoreOrder.biggestDiscount, inStockOnly: true),
      onClosed: (v) => closed = v,
    );

    await tester.tap(find.text('مسح الكل'));
    await tester.pump();
    await tester.tap(find.text('عرض النتائج'));
    await tester.pumpAndSettle();

    expect(closed?.order, StoreOrder.recommended);
    expect(closed?.inStockOnly, isFalse);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('320 px wide at text ${scale}x: no overflow and every choice can be reached', (
      tester,
    ) async {
      await open(tester, width: 320, scale: scale);

      expect(tester.takeException(), isNull);
      for (final l in ['الكل', 'الأعلى نقاطاً', 'الأعلى خصماً']) {
        await tester.ensureVisible(find.text(l));
        expect(tester.getRect(find.text(l)).width, lessThanOrEqualTo(320), reason: l);
      }
      await tester.ensureVisible(find.text('عرض النتائج'));
      expect(tester.takeException(), isNull);
    });
  }
}
