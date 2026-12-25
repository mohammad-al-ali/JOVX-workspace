import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_colors.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_whatsapp_button.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

void main() {
  Future<void> pump(WidgetTester t, Widget button) => t.pumpWidget(
    MaterialApp(
      theme: JovxPremiumTheme.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: button)),
      ),
    ),
  );

  ButtonStyle style(WidgetTester t) => t
      .widget<ButtonStyleButton>(
        find.descendant(
          of: find.byType(JovxWhatsappButton),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      )
      .style!;

  for (final compact in [false, true]) {
    testWidgets('green, with the WhatsApp mark and its word '
        '(compact: $compact)', (t) async {
      var taps = 0;
      await pump(
        t,
        JovxWhatsappButton(onPressed: () => taps++, compact: compact),
      );
      expect(find.text('واتساب'), findsOneWidget);
      expect(find.byIcon(PhosphorIcons.whatsappLogoFill), findsOneWidget);
      expect(style(t).backgroundColor!.resolve({}), JovxColors.whatsapp);
      expect(style(t).foregroundColor!.resolve({}), JovxColors.white);
      await t.tap(find.byType(JovxWhatsappButton));
      expect(taps, 1);
    });
  }

  testWidgets('a screen brings its own words; null turns it off', (t) async {
    await pump(
      t,
      const JovxWhatsappButton(onPressed: null, label: 'تواصل عبر واتساب'),
    );
    expect(find.text('تواصل عبر واتساب'), findsOneWidget);
    expect(
      style(t).backgroundColor!.resolve({WidgetState.disabled}),
      isNot(JovxColors.whatsapp),
    );
  });

  test('white words on the green stay readable (WCAG AA)', () {
    final light = JovxColors.white.computeLuminance() + .05;
    final dark = JovxColors.whatsapp.computeLuminance() + .05;
    expect(light / dark, greaterThanOrEqualTo(4.5));
  });
}
