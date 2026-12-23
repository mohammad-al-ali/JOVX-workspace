import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/widgets/admin_widgets.dart';

void main() {
  testWidgets('admin filter strip stays single-line on narrow screens', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAdminTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 220,
            child: AdminFilterStrip(
              children: const [
                ChoiceChip(label: Text('بانتظار المراجعة'), selected: true),
                ChoiceChip(label: Text('مقبولة'), selected: false),
                ChoiceChip(label: Text('مرفوضة'), selected: false),
                ChoiceChip(label: Text('الكل'), selected: false),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('الكل'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
