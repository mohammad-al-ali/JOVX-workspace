import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/brand/jovx_mark.dart';
import '../../../core/localization/jovx_language_selector.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_motion.dart';

class OnboardingScreen extends StatefulWidget {
  final JovxController controller;

  const OnboardingScreen({
    super.key,
    required this.controller,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() => widget.controller.completeOnboarding();

  Future<void> _skip() => _finish();

  Future<void> _next() async {
    if (_page >= 1) {
      await _finish();
      return;
    }
    await _pages.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<JovxAppLanguage>(
        valueListenable: widget.controller.languageNotifier,
        builder: (context, language, _) => _buildContent(context, language),
      );

  Widget _buildContent(BuildContext context, JovxAppLanguage language) {
    final text = JovxEntryStrings(language);

    return Directionality(
      textDirection: language.textDirection,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final short = constraints.maxHeight < 720;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Row(
                      children: [
                        const JovxWordmark(symbolSize: 28),
                        const Spacer(),
                        if (_page < 1)
                          TextButton(onPressed: _skip, child: Text(text.skip))
                        else
                          const SizedBox(height: 48),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, short ? 4 : 10, 20, 0),
                    child: JovxLanguageSelector(
                      selected: language,
                      onChanged: widget.controller.setAppLanguage,
                      compact: short,
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      onPageChanged: (value) => setState(() => _page = value),
                      children: _artworkFor(language),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, short ? 8 : 12, 24, short ? 14 : 22),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(2, (index) {
                            final active = index == _page;
                            return AnimatedContainer(
                              duration: JovxMotionSpec.fast,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: active ? 28 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active ? JovxColors.evergreen : JovxColors.lightGray,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            );
                          }),
                        ),
                        SizedBox(height: short ? 12 : 18),
                        FilledButton(
                          onPressed: _next,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(19),
                            ),
                          ),
                          child: Text(_page == 1 ? text.start : text.next),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ArtworkOnboardingPage extends StatelessWidget {
  final String asset;
  final String description;
  const _ArtworkOnboardingPage({required this.asset, required this.description});
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Image.asset(asset, fit: BoxFit.contain, semanticLabel: description),
    ),
  );
}


// The illustration and its embedded copy change together for every entry language.
List<Widget> _artworkFor(JovxAppLanguage language) => switch (language) {
  JovxAppLanguage.ar => const [
    _ArtworkOnboardingPage(
      asset: 'assets/onboarding/discovery.png',
      description: 'تسوق وأنت بالبيت. اكتشف أفضل العروض والخصومات والخدمات من حولك بضغطة زر.',
    ),
    _ArtworkOnboardingPage(
      asset: 'assets/onboarding/rewards.png',
      description: 'هدايا وجوائز ومكافآت. توفير في كل شيء. يمكنك تجميع نقاطك من عمليات الشراء المختلفة والحصول على عدة ميزات.',
    ),
  ],
  JovxAppLanguage.en => const [
    _ArtworkOnboardingPage(
      asset: 'assets/onboarding/discovery_en.webp',
      description: 'Shop from home. Discover the best offers, discounts and services around you. At the tap of a button.',
    ),
    _ArtworkOnboardingPage(
      asset: 'assets/onboarding/rewards_en.webp',
      description: 'Gifts, prizes, rewards. Save on everything. Collect points with every purchase and enjoy more benefits.',
    ),
  ],
  JovxAppLanguage.ku => const [
    _ArtworkOnboardingPage(
      asset: 'assets/onboarding/discovery_ku.webp',
      description: 'Ji malê kirînê bike. Baştirîn pêşniyar, daxistin û xizmetên li derdora xwe bibîne. Bi tenê yek pêlê.',
    ),
    _ArtworkOnboardingPage(
      asset: 'assets/onboarding/rewards_ku.webp',
      description: 'Diyarî, xelat, mukafat. Li her tiştî teserûf bike. Bi kirînên xwe xalan berhev bike û ji gelek avantajên din sûd werbigire.',
    ),
  ],
};
