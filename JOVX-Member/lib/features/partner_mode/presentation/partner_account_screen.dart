import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import 'partner_home_controller.dart';

/// The partner's account page. For now: who is signed in, and sign-out. The profile
/// (contact phone, stores) arrives with its own screens.
class PartnerAccountScreen extends StatelessWidget {
  const PartnerAccountScreen({super.key, required this.controller, required this.onSignOut, required this.signingOut});

  final PartnerHomeController controller;
  final VoidCallback onSignOut;
  final bool signingOut;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: const JovxMemberBar(title: JovxPartnerHomeStrings.accountTitle),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final header = controller.header.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(JovxRadii.lg),
                border: Border.all(color: JovxColors.lightGray),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(color: JovxColors.mintSoft, shape: BoxShape.circle),
                    child: const Icon(Icons.storefront_rounded, color: JovxColors.evergreen),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(header?.partnerName ?? '', style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 18)),
                        if (header != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            header.storeName.isEmpty ? JovxPartnerHomeStrings.defaultStore : header.storeName,
                            style: JovxTypography.body.copyWith(color: JovxColors.gray, fontSize: 13),
                          ),
                          Text(
                            header.owner ? JovxPartnerHomeStrings.roleOwner : JovxPartnerHomeStrings.roleEmployee,
                            style: JovxTypography.caption.copyWith(color: JovxColors.emerald, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('partner-sign-out'),
              onPressed: signingOut ? null : onSignOut,
              icon: signingOut
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.logout_rounded),
              label: const Text(JovxPartnerHomeStrings.signOut),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: JovxColors.error),
            ),
          ],
        );
      },
    ),
  );
}
