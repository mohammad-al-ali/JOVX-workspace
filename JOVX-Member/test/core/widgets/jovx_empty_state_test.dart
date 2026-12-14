import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_empty_state.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: JovxPremiumTheme.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    ),
  );

  testWidgets('shows icon, title and subtitle centred', (tester) async {
    await pump(
      tester,
      const JovxEmptyState(
        icon: Icons.storefront_outlined,
        title: 'لا نتائج',
        subtitle: 'جرّب تصنيفاً آخر',
      ),
    );

    expect(find.byIcon(Icons.storefront_outlined), findsOneWidget);
    expect(find.text('لا نتائج'), findsOneWidget);
    expect(find.text('جرّب تصنيفاً آخر'), findsOneWidget);
    final screen = tester.getCenter(find.byType(Scaffold)).dx;
    expect(tester.getCenter(find.text('لا نتائج')).dx, closeTo(screen, 1));
  });

  testWidgets('the subtitle is optional: a one line empty state', (
    tester,
  ) async {
    await pump(
      tester,
      const JovxEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'لا توجد عمليات',
      ),
    );

    expect(find.text('لا توجد عمليات'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('a long title wraps centred, not at the start', (tester) async {
    await pump(
      tester,
      JovxEmptyState(
        icon: Icons.favorite_border_rounded,
        title: List.filled(14, 'مفضلة فاضية حالياً').join(' '),
        subtitle: 'x',
      ),
    );

    final title = tester.widget<Text>(find.textContaining('مفضلة'));
    expect(title.textAlign, TextAlign.center);
  });
}
