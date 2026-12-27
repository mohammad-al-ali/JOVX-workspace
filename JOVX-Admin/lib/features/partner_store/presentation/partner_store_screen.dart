import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_form_section.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../../partner_registration/partner_registration_providers.dart';
import '../../store_locations/presentation/store_locations_screen.dart';
import '../domain/partner_store.dart';
import '../partner_store_providers.dart';
import 'partner_store_controller.dart';
import 'partner_store_sections.dart';
import 'partner_store_strings.dart';
import 'store_edit_screen.dart';
import 'store_hours_screen.dart';

/// Everything administration may change about one partner store, on the
/// Spring server: its details, its opening hours, its map point and whether
/// members see it. Pops `true` when something changed.
class PartnerStoreScreen extends ConsumerStatefulWidget {
  const PartnerStoreScreen({
    super.key,
    required this.partnerId,
    required this.partnerName,
    required this.storeId,
    this.storeName = '',
  });

  final String partnerId;
  final String partnerName;
  final String storeId;

  /// Shown in the bar until the store is read.
  final String storeName;

  @override
  ConsumerState<PartnerStoreScreen> createState() => _PartnerStoreScreenState();
}

class _PartnerStoreScreenState extends ConsumerState<PartnerStoreScreen> {
  late final controller = PartnerStoreController(
    ref.read(partnerStoreRepositoryProvider),
    widget.partnerId,
    widget.storeId,
  );

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<T?> _open<T>(Widget page) =>
      Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

  Future<void> _edit(ManagedStore store) async {
    final saved = await _open<bool>(
      StoreEditScreen(
        store: store,
        loadOptions: ref.read(partnerRegistrationRepositoryProvider).options,
        onSave: controller.save,
      ),
    );
    if (saved == true && mounted) showAdminSnack(context, PartnerStoreStrings.saved);
  }

  Future<void> _editHours(ManagedStore store) async {
    final saved = await _open<bool>(
      StoreHoursScreen(initial: store.hours, onSave: controller.setHours),
    );
    if (saved == true && mounted) showAdminSnack(context, PartnerStoreStrings.hoursSaved);
  }

  Future<void> _location() async {
    await _open<void>(
      StoreLocationsScreen(partnerId: widget.partnerId, partnerName: widget.partnerName),
    );
    await controller.refreshAfterEdit();
  }

  Future<void> _setSuspended(ManagedStore store, bool suspended) async {
    final ok = await confirmAdmin(
      context,
      title: suspended
          ? PartnerStoreStrings.suspendTitle(store.name)
          : PartnerStoreStrings.reactivateTitle(store.name),
      body: suspended ? PartnerStoreStrings.suspendBody : PartnerStoreStrings.reactivateBody,
      confirm: suspended ? PartnerStoreStrings.suspend : PartnerStoreStrings.reactivate,
      destructive: suspended,
    );
    if (!ok) return;
    final failure = await controller.setSuspended(suspended);
    if (!mounted) return;
    showAdminSnack(
      context,
      failure == null
          ? (suspended ? PartnerStoreStrings.suspendedDone : PartnerStoreStrings.reactivated)
          : PartnerStoreStrings.actionFailure(failure),
      error: failure != null,
    );
  }

  Widget _body() {
    final store = controller.store;
    if (store == null) {
      final failure = controller.loadFailure;
      if (failure == null) return const Center(child: CircularProgressIndicator());
      return AdminLoadProblem(
        message: PartnerStoreStrings.loadFailure(failure),
        onRetry: controller.loading ? null : controller.load,
      );
    }
    final busy = controller.busy;
    const gap = SizedBox(height: AdminSpace.sm);
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AdminSpace.md),
        children: [
          if (busy || controller.loading) const LinearProgressIndicator(),
          StoreHeader(store: store),
          StoreStateBanner(store: store),
          gap,
          StoreDetailsSection(store: store, onEdit: busy ? null : () => _edit(store)),
          gap,
          StoreHoursSection(hours: store.hours, onEdit: busy ? null : () => _editHours(store)),
          gap,
          AdminFormSection(
            icon: Icons.place_outlined,
            title: PartnerStoreStrings.mapSection,
            children: [
              Text(
                store.hasLocation ? PartnerStoreStrings.hasLocation : PartnerStoreStrings.noLocation,
                key: const Key('store-location-state'),
                style: TextStyle(
                  color: store.hasLocation ? AdminPalette.success : AdminPalette.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
              AdminLinkRow(
                key: const Key('store-edit-location'),
                icon: Icons.map_outlined,
                label: PartnerStoreStrings.editLocation,
                onTap: _location,
              ),
            ],
          ),
          // A store waiting for its partner's activation has no state to change yet.
          if (store.active || store.suspended) ...[
            gap,
            AdminFormSection(
              icon: Icons.toggle_on_outlined,
              title: PartnerStoreStrings.stateSection,
              children: [
                if (store.active)
                  AdminLinkRow(
                    key: const Key('store-suspend'),
                    icon: Icons.pause_circle_outline,
                    label: PartnerStoreStrings.suspend,
                    note: PartnerStoreStrings.suspendActionNote,
                    danger: true,
                    onTap: busy ? null : () => _setSuspended(store, true),
                  )
                else
                  AdminLinkRow(
                    key: const Key('store-reactivate'),
                    icon: Icons.play_circle_outline,
                    label: PartnerStoreStrings.reactivate,
                    note: PartnerStoreStrings.reactivateNote,
                    onTap: busy ? null : () => _setSuspended(store, false),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, controller.changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            controller.store?.name ??
                (widget.storeName.isEmpty ? PartnerStoreStrings.title : widget.storeName),
          ),
        ),
        body: _body(),
      ),
    ),
  );
}
