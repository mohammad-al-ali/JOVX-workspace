import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_ratings.dart';
import 'partner_ratings_strings.dart';

/// One rating in the moderation list, with its hide or restore action.
class PartnerRatingTile extends StatelessWidget {
  const PartnerRatingTile({
    super.key,
    required this.rating,
    required this.strings,
    required this.busy,
    required this.onHide,
    required this.onRestore,
    this.showPartner = true,
  });

  final PartnerRating rating;
  final PartnerRatingsStrings strings;

  /// A hide or restore of this rating is on its way to the server.
  final bool busy;
  final VoidCallback onHide;
  final VoidCallback onRestore;

  /// Off when the whole list belongs to one partner.
  final bool showPartner;

  @override
  Widget build(BuildContext context) {
    const mutedStyle = TextStyle(color: AdminPalette.muted, fontSize: 13);
    final reason = rating.reasonLabel;
    final partnerName = rating.partnerName ?? strings.unknownPartner;
    final memberName = rating.memberName ?? strings.unknownMember;
    final hiddenReason = rating.hiddenReason;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    showPartner ? partnerName : memberName,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
                AdminStatusChip(
                  rating.isHidden ? 'blocked' : 'active',
                  label: rating.isHidden ? strings.statusHidden : strings.statusVisible,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Semantics(
                  label: strings.starsLabel(rating.stars),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var star = 1; star <= 5; star++)
                          Icon(
                            star <= rating.stars ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 20,
                            color: AdminPalette.gold,
                          ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Text(dateText(rating.createdAt.toIso8601String()), style: mutedStyle),
              ],
            ),
            if (showPartner) ...[
              const SizedBox(height: 6),
              Text(strings.memberLine(memberName)),
            ],
            if (reason != null && reason.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(strings.reasonLine(reason)),
            ],
            if (rating.isHidden && hiddenReason != null && hiddenReason.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(strings.hiddenReasonLine(hiddenReason), style: mutedStyle),
            ],
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: rating.isHidden
                  ? TextButton.icon(
                      onPressed: busy ? null : onRestore,
                      icon: const Icon(Icons.visibility_outlined),
                      label: Text(strings.restore),
                    )
                  : TextButton.icon(
                      onPressed: busy ? null : onHide,
                      style: TextButton.styleFrom(foregroundColor: AdminPalette.danger),
                      icon: const Icon(Icons.visibility_off_outlined),
                      label: Text(strings.hide),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
