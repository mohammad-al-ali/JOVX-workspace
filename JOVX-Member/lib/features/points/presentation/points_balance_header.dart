import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_spacing.dart';

/// The green header at the top of the points page, one design for the card
/// holder and the family member: the page title, then the balance label and
/// figure. What differs is only the text passed in: [subtitle] (holder),
/// [note] under the figure (family member), [valueLine] (holder).
class PointsBalanceHeader extends StatelessWidget {
  const PointsBalanceHeader({
    super.key,
    required this.title,
    required this.label,
    required this.balance,
    this.subtitle,
    this.note,
    this.valueLine,
  });

  final String title;
  final String label;

  /// The balance, already formatted.
  final String balance;
  final String? subtitle;
  final String? note;
  final String? valueLine;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final height =
            (constraints.maxWidth / 2).clamp(210.0, 300.0) *
            (scale > 1 ? scale : 1);
        return Container(
          key: const Key('points-balance'),
          constraints: BoxConstraints(minHeight: height),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: JovxColors.evergreen,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/visual_identity/points_store_banner.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                heightFactor: 1,
                child: FractionallySizedBox(
                  widthFactor: .60,
                  child: Padding(
                    padding: const EdgeInsets.all(JovxSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              color: JovxColors.mint,
                              fontSize: 12,
                            ),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.stars_rounded,
                                color: Color(0xFFFFE8B9),
                                size: 25,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                balance,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (note != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            note!,
                            key: const Key('points-holder-note'),
                            style: const TextStyle(
                              color: JovxColors.mint,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        if (valueLine != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            valueLine!,
                            key: const Key('points-value'),
                            style: const TextStyle(
                              color: JovxColors.mint,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
