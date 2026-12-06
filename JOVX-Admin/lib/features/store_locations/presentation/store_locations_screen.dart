import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_providers.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import '../../partners/partner_edit_screen.dart'
    show BranchLocationPickerScreen;
import '../data/api_store_location_repository.dart';
import '../domain/store_locations.dart';
import 'store_locations_controller.dart';
import 'store_locations_strings.dart';

final storeLocationRepositoryProvider = Provider<StoreLocationRepository>(
  (ref) => ApiStoreLocationRepository(ref.watch(jovxApiProvider)),
);

/// Picks a point on the map; null when cancelled.
typedef PickStoreLocation =
    Future<LatLng?> Function(BuildContext context, LatLng? initial);

Future<LatLng?> _pickOnMap(BuildContext context, LatLng? initial) =>
    Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => BranchLocationPickerScreen(initial: initial),
      ),
    );

/// A partner's stores on the Spring server, each with its map point (owner
/// choice 2026-12-05): members see distances and "nearest" from these points.
class StoreLocationsScreen extends ConsumerStatefulWidget {
  final String partnerId;
  final String partnerName;
  final PickStoreLocation pickLocation;

  const StoreLocationsScreen({
    super.key,
    required this.partnerId,
    required this.partnerName,
    this.pickLocation = _pickOnMap,
  });

  @override
  ConsumerState<StoreLocationsScreen> createState() =>
      _StoreLocationsScreenState();
}

class _StoreLocationsScreenState extends ConsumerState<StoreLocationsScreen> {
  late final controller = StoreLocationsController(
    ref.read(storeLocationRepositoryProvider),
    widget.partnerId,
  )..load();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _edit(PartnerStore store) async {
    if (controller.saving != null) return;
    final point = await widget.pickLocation(
      context,
      store.hasLocation ? LatLng(store.latitude!, store.longitude!) : null,
    );
    if (point == null || !mounted) return;
    final failure = await controller.setLocation(
      store,
      point.latitude,
      point.longitude,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    showAdminSnack(
      context,
      failure == null
          ? StoreLocationsStrings.saved
          : StoreLocationsStrings.failure(failure),
      error: failure != null,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(StoreLocationsStrings.title(widget.partnerName)),
    ),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final stores = controller.stores;
        if (controller.loading && stores.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.failed && stores.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(StoreLocationsStrings.loadFailed),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: controller.load,
                  child: const Text(StoreLocationsStrings.retry),
                ),
              ],
            ),
          );
        }
        if (stores.isEmpty) {
          return const Center(child: Text(StoreLocationsStrings.empty));
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(
                  StoreLocationsStrings.hint,
                  style: TextStyle(color: AdminPalette.muted, fontSize: 12),
                ),
              ),
              for (final store in stores)
                _StoreTile(
                  store: store,
                  saving: controller.saving == store.id,
                  onTap: controller.saving == null ? () => _edit(store) : null,
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _StoreTile extends StatelessWidget {
  final PartnerStore store;
  final bool saving;
  final VoidCallback? onTap;
  const _StoreTile({
    required this.store,
    required this.saving,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = switch (store.status) {
      'SUSPENDED' => StoreLocationsStrings.suspended,
      'PENDING' => StoreLocationsStrings.pending,
      _ => '',
    };
    return Card(
      child: ListTile(
        key: ValueKey('store-location-${store.id}'),
        onTap: onTap,
        leading: Icon(
          store.hasLocation ? Icons.location_on : Icons.location_off_outlined,
          color: store.hasLocation
              ? AdminPalette.brandHighlight
              : AdminPalette.gold,
        ),
        title: Text(
          status.isEmpty ? store.name : '${store.name} · $status',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (StoreLocationsStrings.place(store).isNotEmpty)
              Text(StoreLocationsStrings.place(store)),
            Text(
              store.hasLocation
                  ? StoreLocationsStrings.coordinates(store)
                  : StoreLocationsStrings.noLocation,
              key: ValueKey('store-location-point-${store.id}'),
              textDirection: store.hasLocation ? TextDirection.ltr : null,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: store.hasLocation ? AdminPalette.ink : AdminPalette.gold,
              ),
            ),
          ],
        ),
        trailing: saving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.edit_location_alt_outlined),
      ),
    );
  }
}
