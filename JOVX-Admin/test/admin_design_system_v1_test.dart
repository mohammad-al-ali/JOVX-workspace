import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/core/theme/admin_tokens.dart';
import 'package:jovx_admin_flutter/widgets/admin_widgets.dart';

void main() {
  test('admin identity shares JOVX brand palette', () {
    expect(AdminPalette.forest, const Color(0xFF0F3D32));
    expect(AdminPalette.emerald, const Color(0xFF16C47F));
    expect(AdminPalette.gold, const Color(0xFFE4A93A));
  });

  test('admin theme matches Member primary and accent roles', () {
    final theme = buildAdminTheme();
    expect(theme.colorScheme.primary, AdminPalette.forest);
    expect(theme.colorScheme.secondary, AdminPalette.emerald);
    expect(theme.colorScheme.onSecondary, AdminPalette.ink);
    expect(theme.colorScheme.secondaryContainer, AdminPalette.mint);
    expect(theme.colorScheme.tertiary, AdminPalette.gold);
    expect(theme.scaffoldBackgroundColor, AdminPalette.canvas);
  });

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

  testWidgets('admin hero renders system message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAdminTheme(),
        home: const Scaffold(
          body: AdminHero(
            eyebrow: 'JOVX CONTROL CENTER',
            title: 'النظام يعمل من مكان واحد',
            subtitle: '5 شركاء فعالين',
            icon: Icons.shield_outlined,
          ),
        ),
      ),
    );

    expect(find.text('JOVX CONTROL CENTER'), findsOneWidget);
    expect(find.text('النظام يعمل من مكان واحد'), findsOneWidget);
  });
}
