import 'package:flutter/material.dart';

import '../../core/focus/admin_focus.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/state/admin_overview_controller.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../cards/cards_screen.dart';
import '../codes/activation_codes_screen.dart';
import '../membership_sale/presentation/membership_sale_screen.dart';
import '../membership_sale/presentation/membership_sale_strings.dart';
import '../renewal_contact/presentation/renewal_contact_screen.dart';
import '../renewal_contact/presentation/renewal_contact_strings.dart';
import 'members_screen.dart';
import 'membership_review_screen.dart';
import 'renewal_review_screen.dart';
import 'membership_invite_dialog.dart';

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
  final reviewKey = GlobalKey<MembershipReviewScreenState>();
  final renewalsKey = GlobalKey<RenewalReviewScreenState>();
  int selected = 0;
  bool renewals = false;
  AdminRepository get repository => widget.overview.repository;
  bool allows(AdminCapability value) => widget.capabilities.allows(value);
  static const renewalContactEntryValue = 'renewal-contact';
  bool get showCodesEntry => allows(AdminCapability.activationCodes);
  // The server enforces SUPER_ADMIN; this only hides the entry.
  bool get showRenewalContactEntry => widget.capabilities.role == 'super_admin';
  Future<void> openRenewalContact() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const RenewalContactScreen()),
  );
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
        if (renewals) {
          await renewalsKey.currentState?.load();
        } else {
          await reviewKey.currentState?.load();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = <int, String>{
      if (allows(AdminCapability.membersRead)) 0: 'الأعضاء',
      if (allows(AdminCapability.cardsRead)) 1: 'البطاقات',
      if (allows(AdminCapability.membershipReview)) 2: 'طلبات العضوية',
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
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'الأعضاء',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AdminPalette.forest,
                  ),
                ),
              ),
              if (showCodesEntry || showRenewalContactEntry)
                PopupMenuButton<String>(
                  tooltip: 'أدوات العضوية',
                  onSelected: (value) {
                    if (value == renewalContactEntryValue) {
                      openRenewalContact();
                    } else {
                      widget.onOpenDestination(
                        const AdminRouteIntent(
                          AdminDestinationId.activationCodes,
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    if (showCodesEntry)
                      const PopupMenuItem(
                        value: 'codes',
                        child: Text('أكواد التفعيل الصادرة'),
                      ),
                    if (showRenewalContactEntry)
                      const PopupMenuItem(
                        key: Key('members-menu-renewal-contact'),
                        value: renewalContactEntryValue,
                        child: Text(RenewalContactStrings.menuEntry),
                      ),
                  ],
                ),
            ],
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
        if (selected == 0 && allows(AdminCapability.activationCodes))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: FilledButton.icon(
              onPressed: () => showMembershipInvite(context, repository),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('إضافة عضو · رمز تفعيل'),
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
        if (selected == 2)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('طلبات جديدة'),
                  selected: !renewals,
                  onSelected: (_) => setState(() => renewals = false),
                ),
                ChoiceChip(
                  label: const Text('طلبات التجديد'),
                  selected: renewals,
                  onSelected: (_) => setState(() => renewals = true),
                ),
              ],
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
            _ =>
              renewals
                  ? RenewalReviewScreen(
                      key: renewalsKey,
                      embedded: true,
                    )
                  : MembershipReviewScreen(
                      key: reviewKey,
                      repository: repository,
                      embedded: true,
                    ),
          },
        ),
      ],
    );
  }
}

class CardsAndActivationScreen extends StatelessWidget {
  const CardsAndActivationScreen({
    super.key,
    required this.repository,
    required this.canWriteCards,
    required this.showActivationCodes,
    this.initialTabIndex = 0,
  });
  final AdminRepository repository;
  final bool canWriteCards, showActivationCodes;
  final int initialTabIndex;
  @override
  Widget build(BuildContext context) {
    if (!showActivationCodes) {
      return Scaffold(
        appBar: AppBar(title: const Text('البطاقات')),
        body: CardsScreen(repository: repository, canWrite: canWriteCards),
      );
    }
    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('البطاقات والتفعيل'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'البطاقات'),
              Tab(text: 'أكواد التفعيل'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            CardsScreen(repository: repository, canWrite: canWriteCards),
            ActivationCodesScreen(repository: repository, embedded: true),
          ],
        ),
      ),
    );
  }
}
