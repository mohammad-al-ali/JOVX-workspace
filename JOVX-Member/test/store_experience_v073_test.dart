import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_widgets.dart';

void main() {
  test('store value identity uses JOVX gold', () {
    expect(
      JovxColors.warmAccent,
      const Color(0xFFE4A93A),
    );
  });

  testWidgets('store status pill renders human status', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StoreStatusPill(
            status: 'preparing',
          ),
        ),
      ),
    );

    expect(
      find.text('قيد التجهيز'),
      findsOneWidget,
    );
  });

  testWidgets('value badge renders', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StoreBadge(
            '-20%',
            value: true,
          ),
        ),
      ),
    );

    expect(find.text('-20%'), findsOneWidget);
  });
}
