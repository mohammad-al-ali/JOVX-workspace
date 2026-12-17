import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_guest_gate_strings.dart';
import '../../../core/router/customer_home_navigation.dart';
import '../../account/presentation/privacy_hub_screen.dart';
import '../../auth/presentation/guest_gate.dart';

/// The profile page's body for a visitor: sign in, activate the card, the
/// privacy pages and the support note. It stays a page (not the gate sheet).
class ProfileGuestBody extends StatelessWidget {
  const ProfileGuestBody({
    super.key,
    required this.controller,
    required this.onSupportInfo,
  });

  final JovxController controller;
  final VoidCallback onSupportInfo;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 110),
      children: [
        const CircleAvatar(
          radius: 38,
          child: Icon(Icons.person_outline, size: 38),
        ),
        const SizedBox(height: 12),
        const Text(
          JovxGuestGateStrings.profileTitle,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          JovxGuestGateStrings.profileBody,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          key: const Key('guest-profile-sign-in'),
          onPressed: () => CustomerHomeNavigation.goLogin(context),
          icon: const Icon(Icons.login),
          label: const Text(JovxGuestGateStrings.profileSignIn),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const Key('guest-profile-activate'),
          onPressed: () => openGuestCardActivation(
            Navigator.of(context, rootNavigator: true),
            controller,
          ),
          icon: const Icon(Icons.credit_card),
          label: const Text(JovxGuestGateStrings.activateCard),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text(JovxGuestGateStrings.profilePrivacyTitle),
                subtitle: const Text(
                  JovxGuestGateStrings.profilePrivacySubtitle,
                ),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const PrivacyHubScreen(allowAccountDeletion: false),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.support_agent),
                title: const Text(JovxGuestGateStrings.profileSupportTitle),
                subtitle: const Text(
                  JovxGuestGateStrings.profileSupportSubtitle,
                ),
                trailing: const Icon(Icons.login),
                onTap: onSupportInfo,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
