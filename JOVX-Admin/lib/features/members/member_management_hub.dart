import 'package:flutter/material.dart';

import '../../core/focus/admin_focus.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/state/admin_overview_controller.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../cards/cards_screen.dart';
import '../membership_sale/presentation/membership_sale_screen.dart';
import '../membership_sale/presentation/membership_sale_strings.dart';
import 'member_hub_strings.dart';
import 'members_screen.dart';
import 'renewal_review_screen.dart';

class MemberManagementHub extends StatefulWidget {
  const MemberManagementHub({
    super.key,
    required this.overview,
    required this.capabilities,
    required this.onOpenDestination,
  });
  final AdminOverviewController overview;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpenDestination;
  @override
  State<MemberManagementHub> createState() => MemberManagementHubState();
}

class MemberManagementHubState extends State<MemberManagementHub> {
  final membersKey = GlobalKey<MembersScreenState>();
  final cardsKey = GlobalKey<CardsScreenState>();
  final renewalsKey = GlobalKey<RenewalReviewScreenState>();
  int selected = 0;
  AdminRepository get repository => widget.overview.repository;
  bool allows(AdminCapability value) => widget.capabilities.allows(value);
  // The lists here still read Supabase, so a Spring sale does not appear in
  // them; nothing to reload afterwards.
  Future<void> sellMembership() => Navigator.of(
    context,
  ).push<bool>(MaterialPageRoute(builder: (_) => const MembershipSaleScreen()));

  Future<void> refresh() async {
    switch (selected) {
      case 0:
        await membersKey.currentState?.load();
      case 1:
        await cardsKey.currentState?.load();
      case 2:
        await renewalsKey.currentState?.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = <int, String>{
      if (allows(AdminCapability.membersRead)) 0: 'الأعضاء',
      if (allows(AdminCapability.cardsRead)) 1: 'البطاقات',
      if (allows(AdminCapability.membershipReview))
        2: MemberHubStrings.renewalRequests,
    };
    if (sections.isEmpty) {
      return const Center(
        child: Text('لا توجد أدوات عضوية متاحة لهذا الحساب.'),
      );
    }
    if (!sections.containsKey(selected)) selected = sections.keys.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: const Text(
            'إدارة العضوية',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AdminPalette.forest,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final entry in sections.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: AdminFocusGlow(
                    enabled:
                        AdminFocusScope.of(context) ==
                        AdminFocus.membershipSupport,
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: selected == entry.key,
                      showCheckmark: false,
                      selectedColor: AdminPalette.forest,
                      labelStyle: TextStyle(
                        color: selected == entry.key
                            ? AdminPalette.surface
                            : AdminPalette.forest,
                      ),
                      onSelected: (_) => setState(() => selected = entry.key),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // The sale on the Spring API; the server enforces `member.manage`.
        if (selected != 2 && allows(AdminCapability.membersWrite))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: OutlinedButton.icon(
              key: const Key('sell-membership'),
              onPressed: sellMembership,
              icon: const Icon(Icons.credit_card),
              label: Text(const MembershipSaleStrings().entry),
            ),
          ),
        Expanded(
          child: switch (selected) {
            0 => MembersScreen(
              key: membersKey,
              repository: repository,
              canWrite: allows(AdminCapability.membersWrite),
              canReview: allows(AdminCapability.membershipReview),
            ),
            1 => CardsScreen(
              key: cardsKey,
              repository: repository,
              canWrite: allows(AdminCapability.cardsWrite),
            ),
            _ => RenewalReviewScreen(key: renewalsKey, embedded: true),
          },
        ),
      ],
    );
  }
}
