import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('multilingual onboarding is entry-only and preserves signed-in Arabic UI', () {
    final main = File('lib/main.dart').readAsStringSync();
    final controller =
        File('lib/core/app/jovx_controller.dart').readAsStringSync();
    final locale =
        File('lib/core/localization/jovx_locale.dart').readAsStringSync();
    final onboarding = File(
      'lib/features/onboarding/presentation/onboarding_screen.dart',
    ).readAsStringSync();
    final login =
        File('lib/features/auth/presentation/login_screen.dart').readAsStringSync();
    final theme =
        File('lib/core/design/jovx_theme.dart').readAsStringSync();
    final typography =
        File('lib/core/design/jovx_typography.dart').readAsStringSync();

    expect(main, contains('OnboardingScreen(controller: controller)'));
    expect(main, contains('if (controller.loggedIn || controller.guest)'));
    expect(main, contains('textDirection: TextDirection.rtl'));
    expect(main, contains('locale: language.materialLocale'));
    expect(main, contains("supportedLocales: const [Locale('ar'), Locale('en')]"));

    expect(controller, contains("'jovx_app_language'"));
    expect(controller, contains("'jovx_onboarding_completed_v1'"));
    expect(controller, contains("savedLanguage ?? 'ar'"));
    expect(controller, isNot(contains('PlatformDispatcher.instance.locale')));
    expect(controller, contains('if (_memberSessionAvailable && !onboardingCompleted)'));

    expect(locale, contains('enum JovxAppLanguage { ar, ku, en }'));
    expect(locale, contains("JovxAppLanguage.ku => 'Kurdî'"));
    expect(locale, contains('TextDirection.rtl : TextDirection.ltr'));
    expect(locale, contains("this == JovxAppLanguage.ar ? const Locale('ar') : const Locale('en')"));

    expect(onboarding, contains('PageView('));
    expect(onboarding, contains('JovxLanguageSelector('));
    expect(onboarding, contains('assets/onboarding/discovery.png'));
    expect(onboarding, contains('assets/onboarding/discovery_en.webp'));
    expect(onboarding, contains('assets/onboarding/discovery_ku.webp'));
    expect(onboarding, contains('assets/onboarding/rewards.png'));
    expect(onboarding, contains('assets/onboarding/rewards_en.webp'));
    expect(onboarding, contains('assets/onboarding/rewards_ku.webp'));
    expect(login, contains('JovxLanguageSelector('));
    expect(login, contains('_arabicOnlyRoute'));

    expect(theme, contains('fontFamily: JovxTypography.family'));
    expect(typography, contains("static const family = 'IBMPlexSansArabic'"));
    expect(typography, contains("'IBMPlexSans'"));
  });
}


