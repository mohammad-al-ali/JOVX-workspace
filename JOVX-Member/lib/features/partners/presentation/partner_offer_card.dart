import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_l10n.dart';

/// One labelled fact of an offer, such as "minimum bill: 1,000".
class PartnerOfferFact {
  final String label;
  final String value;

  /// Dates and other values that read left to right.
  final bool ltr;

  const PartnerOfferFact(this.label, this.value, {this.ltr = false});
}

/// A partner's discount as one card of titled groups: what the discount is,
/// its conditions, its period, what it covers, then a hint for the first use.
/// Groups without content are left out.
class PartnerOfferCard extends StatelessWidget {
  /// "10%", an amount, or a short word for a benefit that is not a number.
  final String value;
  final String title;
  final String subtitle;
  final List<PartnerOfferFact> conditions;
  final List<PartnerOfferFact> period;

  /// What the discount covers; null leaves the group out.
  final String? terms;
  final bool showFirstSavingHint;

  const PartnerOfferCard({
    super.key,
    required this.value,
    required this.title,
    this.subtitle = '',
    this.conditions = const [],
    this.period = const [],
    this.terms,
    this.showFirstSavingHint = false,
  });

  static const _gold = Color(0xFFE8C66B);
  static const _onGold = Color(0xFF063E2D);
  static const _groupTitle = Color(0xFF0E7A5A);

  @override
  Widget build(BuildContext context) {
    final terms = this.terms;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _gold,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      textDirection: value.contains('%')
                          ? TextDirection.ltr
                          : null,
                      style: const TextStyle(
                        color: _onGold,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: JovxColors.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: JovxColors.gray,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (conditions.isNotEmpty) _group(jovxL10n.partnerOfferTerms, _facts(conditions)),
          if (period.isNotEmpty) _group(jovxL10n.partnerOfferDuration, _facts(period)),
          if (terms != null) _termsGroup(terms),
          if (showFirstSavingHint) const _FirstSavingHint(),
        ],
      ),
    );
  }

  static Widget _termsGroup(String terms, {bool divider = true}) => _group(
    jovxL10n.partnerOfferCovers,
    Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        terms,
        style: const TextStyle(
          color: Color(0xFF3D4F48),
          fontSize: 12.5,
          height: 1.7,
        ),
      ),
    ),
    divider: divider,
  );

  static Widget _group(String title, Widget child, {bool divider = true}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          border: divider
              ? const Border(top: BorderSide(color: JovxColors.lightGray))
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _groupTitle,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child,
            ],
          ),
        ),
      );

  static Widget _facts(List<PartnerOfferFact> facts) => Column(
    children: [
      for (var i = 0; i < facts.length; i++)
        DecoratedBox(
          decoration: BoxDecoration(
            border: i == facts.length - 1
                ? null
                : const Border(bottom: BorderSide(color: Color(0xFFF0F3F1))),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  facts[i].label,
                  style: const TextStyle(color: JovxColors.gray, fontSize: 13),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    facts[i].value,
                    // The value sits at the far side from its label.
                    textAlign: facts[i].ltr ? TextAlign.left : TextAlign.end,
                    textDirection: facts[i].ltr ? TextDirection.ltr : null,
                    style: const TextStyle(
                      color: JovxColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// What the discounts cover and the first-use hint, on their own card, for a
/// partner with several offers.
class PartnerOfferNotes extends StatelessWidget {
  final String terms;
  final bool showFirstSavingHint;

  const PartnerOfferNotes({
    super.key,
    required this.terms,
    this.showFirstSavingHint = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PartnerOfferCard._termsGroup(terms, divider: false),
          if (showFirstSavingHint) const _FirstSavingHint(),
        ],
      ),
    );
  }
}

class _FirstSavingHint extends StatelessWidget {
  const _FirstSavingHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: JovxColors.mintSoft,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 15,
            color: JovxColors.warmAccent,
          ),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              jovxL10n.partnerOfferStartSaving,
              style: TextStyle(color: JovxColors.evergreen, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
