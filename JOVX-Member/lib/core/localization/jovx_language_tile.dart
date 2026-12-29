import 'package:flutter/material.dart';

import '../app/jovx_controller.dart';
import '../design/jovx_spacing.dart';
import 'jovx_l10n.dart';
import 'jovx_language_selector.dart';
import 'jovx_locale.dart';

/// The account pages' language row: shows the current language and opens the
/// same selector the entry screens use.
class JovxLanguageTile extends StatelessWidget {
  const JovxLanguageTile({super.key, required this.controller, this.leading = const Icon(Icons.language)});

  final JovxController controller;
  final Widget leading;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showModalBottomSheet<JovxAppLanguage>(
      context: context,
      useRootNavigator: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(JovxSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(jovxL10n.accountLanguage, style: Theme.of(sheetContext).textTheme.titleMedium),
              const SizedBox(height: JovxSpacing.md),
              JovxLanguageSelector(
                selected: controller.appLanguage,
                onChanged: (language) => Navigator.pop(sheetContext, language),
              ),
            ],
          ),
        ),
      ),
    );
    // After the sheet has its answer, so the whole app changes under a closed sheet.
    if (chosen != null) await controller.setAppLanguage(chosen);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<JovxAppLanguage>(
    valueListenable: controller.languageNotifier,
    builder: (context, language, _) => ListTile(
      key: const Key('account-language'),
      leading: leading,
      title: Text(jovxL10n.accountLanguage),
      subtitle: Text(language.selectorLabel),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _choose(context),
    ),
  );
}
