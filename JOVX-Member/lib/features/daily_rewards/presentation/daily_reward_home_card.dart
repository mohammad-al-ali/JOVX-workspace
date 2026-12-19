import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_daily_reward_strings.dart';
import '../../../core/widgets/jovx_snack.dart';

/// The corner radius of the sponsored ad banner this card sits under.
const double _adRadius = 16;

/// "Scratch and win" on Home: an announcement only. The feature is not
/// released: a tap says it is coming soon and nothing is asked of any server.
/// The scratch, daily prizes and "my rewards" pages behind it were removed
/// (owner, 2026-12-14) until they are rebuilt on Spring.
class DailyRewardHomeCard extends StatelessWidget {
  static const comingSoonMessage = JovxDailyRewardStrings.comingSoon;

  const DailyRewardHomeCard({super.key, this.onVisitorTap, this.onFamilyTap});

  /// Set for a signed-out visitor: a tap then calls it (the «احصل على البطاقة»
  /// sheet) instead of showing the member's «coming soon» notice.
  final VoidCallback? onVisitorTap;

  /// Set for a family member: the card is locked for him (the holder's), a tap
  /// calls it (the holder-only sheet with the «احصل على البطاقة» button).
  final VoidCallback? onFamilyTap;

  void _open(BuildContext context) {
    HapticFeedback.selectionClick();
    final visitorTap = onVisitorTap;
    if (visitorTap != null) {
      visitorTap();
      return;
    }
    final familyTap = onFamilyTap;
    if (familyTap != null) {
      familyTap();
      return;
    }
    showJovxSnack(context, comingSoonMessage);
  }

  @override
  Widget build(BuildContext context) {
    // The same frame as the sponsored ad above it on Home: full width, 16:7
    // and 16 px corners (owner request 2026-12-13), so the content sits in
    // one row: badge, text, action.
    final content = AspectRatio(
      aspectRatio: 16 / 7,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFAEC), Color(0xFFFFE3AB)],
          ),
          borderRadius: BorderRadius.circular(_adRadius),
          border: Border.all(color: const Color(0xFFEACB8B)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF287B59), JovxColors.evergreen],
                ),
              ),
              child: const Icon(
                Icons.stars_rounded,
                color: Color(0xFFFFE3A5),
                size: 36,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      JovxDailyRewardStrings.title,
                      style: JovxTypography.title.copyWith(
                        color: JovxColors.evergreen,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    JovxDailyRewardStrings.teaser,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.caption.copyWith(
                      color: const Color(0xFF635335),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 84),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: JovxColors.evergreen,
                borderRadius: BorderRadius.circular(JovxRadii.md),
              ),
              child: Text(
                JovxDailyRewardStrings.action,
                textAlign: TextAlign.center,
                style: JovxTypography.buttonLabel.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('daily-reward-action'),
        onTap: () => _open(context),
        borderRadius: BorderRadius.circular(_adRadius),
        child: content,
      ),
    );
  }
}
