import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_guest_gate_strings.dart';
import '../../../core/widgets/jovx_gate_sheet.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../auth/presentation/guest_gate.dart';

/// The card tab for a visitor: an invitation to the membership instead of a
/// card. Two buttons open the card activation and the sign-in screens on top of
/// this page; backing out of either returns here, still a visitor.
class CardGuestInvitation extends StatelessWidget {
  const CardGuestInvitation({super.key, required this.controller});

  final JovxController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final actions = guestGateActions(controller, closeSheet: false);
    return ColoredBox(
      color: JovxColors.softWhite,
      child: Column(
        children: [
          const JovxMemberBar(),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 110),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.card_membership_rounded,
                      size: 64,
                      color: JovxColors.evergreen,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      JovxGuestGateStrings.cardInviteTitle,
                      key: const Key('card-invite-title'),
                      textAlign: TextAlign.center,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      JovxGuestGateStrings.cardInviteBody,
                      key: const Key('card-invite-body'),
                      textAlign: TextAlign.center,
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      JovxGateButton(action: actions[i]),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
