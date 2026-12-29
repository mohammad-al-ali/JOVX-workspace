import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../partner_ratings/domain/partner_own_ratings_repository.dart';
import '../../partner_ratings/presentation/partner_own_ratings_card.dart';
import 'partner_contact_phone_controller.dart';
import 'partner_contact_phone_section.dart';

/// The partner's contact phone page: the number members open on WhatsApp.
class PartnerContactPhoneScreen extends StatelessWidget {
  const PartnerContactPhoneScreen({super.key, required this.controller});

  final PartnerContactPhoneController controller;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: jovxTextDirection,
    child: Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: JovxPartnerHomeStrings.contactPhoneEntry, showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [PartnerContactPhoneSection(controller: controller)],
      ),
    ),
  );
}

/// The partner's own ratings page: the totals and what members wrote.
class PartnerOwnRatingsScreen extends StatelessWidget {
  const PartnerOwnRatingsScreen({super.key, required this.repository});

  final PartnerOwnRatingsRepository repository;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: jovxTextDirection,
    child: Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: JovxPartnerHomeStrings.ratingsEntry, showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [PartnerOwnRatingsCard(repository: repository)],
      ),
    ),
  );
}
