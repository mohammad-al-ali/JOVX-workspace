import 'package:flutter/material.dart';

import '../design/jovx_colors.dart';
import '../design/jovx_motion.dart';
import 'jovx_locale.dart';
import '../design/jovx_radius.dart';
import '../design/jovx_spacing.dart';

class JovxLanguageSelector extends StatelessWidget {
  final JovxAppLanguage selected;
  final ValueChanged<JovxAppLanguage> onChanged;
  final bool compact;

  const JovxLanguageSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    const languages = [
      JovxAppLanguage.en,
      JovxAppLanguage.ku,
      JovxAppLanguage.ar,
    ];

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: 'Language',
        child: Container(
          constraints: BoxConstraints(maxWidth: compact ? 330 : 360),
          padding: const EdgeInsets.all(JovxSpacing.xxs),
          decoration: BoxDecoration(
            color: JovxColors.white,
            borderRadius: BorderRadius.circular(JovxRadii.pill),
            border: Border.all(color: JovxColors.lightGray),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final language in languages)
                Expanded(
                  child: _LanguageSegment(
                    language: language,
                    selected: language == selected,
                    compact: compact,
                    onTap: () => onChanged(language),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageSegment extends StatelessWidget {
  final JovxAppLanguage language;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _LanguageSegment({
    required this.language,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? JovxColors.evergreen : Colors.transparent,
      borderRadius: BorderRadius.circular(JovxRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
        child: AnimatedContainer(
          duration: JovxMotionSpec.fast,
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 9 : 11,
          ),
          child: Text(
            language.selectorLabel,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              color: selected ? Colors.white : JovxColors.ink,
              fontSize: compact ? 12.5 : 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
