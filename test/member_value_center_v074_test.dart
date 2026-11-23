import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_screen.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';

void main() {
  test('member value identity uses JOVX value colors', () {
    expect(
      JovxColors.warmAccent,
      const Color(0xFFE4A93A),
    );
    expect(
      JovxColors.emerald,
      const Color(0xFF16C47F),
    );
  });

  testWidgets('real QR widget remains present', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MemberQrCode(
            data: 'JX1.test.secure-token',
          ),
        ),
      ),
    );

    final semanticsFinder = find.byWidgetPredicate(
      (widget) => widget is Semantics &&
          widget.properties.label == 'رمز QR لبطاقة JOVX',
    );
    expect(semanticsFinder, findsOneWidget);
    final semantics = tester.widget<Semantics>(semanticsFinder);
    expect(semantics.properties.image, isTrue);
  });

  testWidgets('deferred reward badge is explicit', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StoreDeferredBadge(),
        ),
      ),
    );

    expect(find.text('قريباً'), findsOneWidget);
  });
}
