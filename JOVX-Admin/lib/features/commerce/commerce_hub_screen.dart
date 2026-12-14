import 'package:flutter/material.dart';
import '../../core/focus/admin_focus.dart';
import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/theme/admin_tokens.dart';
import '../../data/admin_repository.dart';
import '../partner_tiers/presentation/partner_tiers_screen.dart';
import '../store_categories/presentation/store_categories_screen.dart';
import '../store_categories/presentation/store_categories_strings.dart';
import '../partners/partners_screen.dart';
import '../store/store_admin_screen.dart';
import '../grocery/grocery_admin_screen.dart';

class CommerceHubScreen extends StatefulWidget {
  const CommerceHubScreen({
    super.key,
    required this.repository,
    required this.capabilities,
    required this.onOpenDestination,
  });
  final AdminRepository repository;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpenDestination;
  @override
  State<CommerceHubScreen> createState() => CommerceHubScreenState();
}

class CommerceHubScreenState extends State<CommerceHubScreen> {
  final partnersKey = GlobalKey<PartnersScreenState>();
  final storeKey = GlobalKey<StoreAdminScreenState>();
  final generalStoreKey = GlobalKey<StoreAdminScreenState>();
  final groceryKey = GlobalKey<GroceryAdminScreenState>();
  int selected = 0;
  bool focusApplied = false;
  Future<void> refresh() async {
    switch (selected) {
      case 0:
        await partnersKey.currentState?.load();
      case 1:
        await storeKey.currentState?.load();
      case 3:
        await generalStoreKey.currentState?.load();
      case 2:
        await groceryKey.currentState?.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!focusApplied) {
      final focus = AdminFocusScope.of(context);
      selected = focus == AdminFocus.grocery
          ? 2
          : focus == AdminFocus.pointsStore
          ? 1
          : focus == AdminFocus.commerce
          ? 3
          : 0;
      focusApplied = true;
    }
    final focus = AdminFocusScope.of(context);
    final sections = <int, String>{
      if (focus == AdminFocus.grocery &&
          widget.capabilities.allows(AdminCapability.groceryManagement))
        2: 'دكان الحارة',
      if (focus == AdminFocus.pointsStore &&
          widget.capabilities.allows(AdminCapability.storeCatalog))
        1: 'متجر النقاط',
      if (focus == AdminFocus.commerce &&
          widget.capabilities.allows(AdminCapability.storeCatalog))
        3: 'المتجر العام',
      if (widget.capabilities.allows(AdminCapability.partners)) 0: 'الشركاء',
      if (widget.capabilities.allows(AdminCapability.partners))
        4: 'رتب الشركاء',
      if (widget.capabilities.allows(AdminCapability.partners))
        5: StoreCategoriesStrings.tab,
      if (widget.capabilities.allows(AdminCapability.storeCatalog))
        3: 'المتجر العام',
      if (widget.capabilities.allows(AdminCapability.storeCatalog))
        1: 'متجر النقاط',
      if (widget.capabilities.allows(AdminCapability.groceryManagement))
        2: 'دكان الحارة',
    };
    if (sections.isEmpty) {
      return const Center(child: Text('لا توجد أدوات متجر متاحة لهذا الحساب.'));
    }
    if (!sections.containsKey(selected)) selected = sections.keys.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Text(
            'الشركاء والمتجر',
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
                        AdminFocusScope.of(
                          context,
                        )?.highlightsCommerce(entry.key) ??
                        false,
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
        Expanded(
          child: switch (selected) {
            0 => PartnersScreen(
              key: partnersKey,
              repository: widget.repository,
            ),
            4 => const PartnerTiersScreen(),
            5 => const StoreCategoriesScreen(),
            1 => StoreAdminScreen(
              key: storeKey,
              section: 'points',
              repository: widget.repository,
              role: widget.capabilities.role,
            ),
            3 => StoreAdminScreen(
              key: generalStoreKey,
              section: 'general',
              repository: widget.repository,
              role: widget.capabilities.role,
            ),
            _ => GroceryAdminScreen(
              key: groceryKey,
              repository: widget.repository,
              managementOnly: true,
              initialTabIndex: 1,
            ),
          },
        ),
      ],
    );
  }
}
