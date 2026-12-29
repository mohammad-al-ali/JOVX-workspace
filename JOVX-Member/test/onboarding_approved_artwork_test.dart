import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_locale.dart';
import 'package:jovx_flutter_clean/features/onboarding/presentation/onboarding_screen.dart';

class _Controller implements JovxController {
  _Controller(JovxAppLanguage language)
      : languageNotifier = ValueNotifier(language);

  @override
  final ValueNotifier<JovxAppLanguage> languageNotifier;
  int completions = 0;

  @override
  Future<void> completeOnboarding() async { completions++; }

  @override
  Future<void> setAppLanguage(JovxAppLanguage language) async {
    languageNotifier.value = language;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String _asset(String page, JovxAppLanguage language) =>
    'assets/onboarding/$page${language == JovxAppLanguage.ar ? '.png' : '_${language.name}.webp'}';

void main() {
  for (final language in JovxAppLanguage.values) {
    testWidgets('${language.name}: both localized pages fit and complete once', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _Controller(language);
      await tester.pumpWidget(MaterialApp(home: OnboardingScreen(controller: controller)));
      await tester.pumpAndSettle();
      expect(find.image(AssetImage(_asset('discovery', language))), findsOneWidget);
      expect(controller.completions, 0);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.image(AssetImage(_asset('rewards', language))), findsOneWidget);
      expect(controller.completions, 0);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(controller.completions, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.languageNotifier.dispose();
    });
  }

  testWidgets('changing language on page two replaces artwork without losing progress', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = _Controller(JovxAppLanguage.ar);
    await tester.pumpWidget(MaterialApp(home: OnboardingScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    for (final language in [JovxAppLanguage.ku, JovxAppLanguage.en, JovxAppLanguage.ar]) {
      // The picker is hidden while Arabic is the only language offered.
      expect(find.text(JovxAppLanguage.en.selectorLabel), findsNothing);
      await controller.setAppLanguage(language);
      await tester.pumpAndSettle();
      expect(controller.languageNotifier.value, language);
      expect(find.image(AssetImage(_asset('rewards', language))), findsOneWidget);
      expect(find.text(JovxEntryStrings(language).start), findsOneWidget);
      expect(controller.completions, 0);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(controller.completions, 1);
    await tester.pumpWidget(const SizedBox());
    controller.languageNotifier.dispose();
  });
}
