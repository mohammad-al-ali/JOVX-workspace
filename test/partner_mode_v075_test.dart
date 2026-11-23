import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_visual.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_status_pill.dart';

void main() {
  testWidgets('Partner Mode v0.7.5 uses the shared JOVX partner visual system', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                PartnerScreenIntro(
                  eyebrow: 'PARTNER MODE',
                  title: 'شريك JOVX',
                  subtitle: 'هوية موحدة',
                ),
                PartnerMetricCard(
                  label: 'توفير الأعضاء',
                  value: '160,000 ل.س',
                  icon: Icons.savings_outlined,
                  emphasis: true,
                ),
                JovxStatusPill(
                  label: '20%',
                  kind: JovxStatusKind.gold,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('PARTNER MODE'), findsOneWidget);
    expect(find.text('توفير الأعضاء'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
  });

  test('Partner visual system stays on Design System v1 colors', () {
    expect(JovxColors.evergreen, const Color(0xFF0F3D32));
    expect(JovxColors.emerald, const Color(0xFF16C47F));
    expect(JovxColors.warmAccent, const Color(0xFFE4A93A));
  });
}
