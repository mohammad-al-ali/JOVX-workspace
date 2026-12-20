import 'package:flutter/material.dart';

import '../../../widgets/admin_widgets.dart';
import '../domain/points_store.dart';
import 'cancel_reservation_dialog.dart';
import 'points_store_strings.dart';
import 'points_store_widgets.dart';
import 'reservation_tile.dart';
import 'reservations_controller.dart';

/// Reservations from the operations log. With [waitingOnly] it is «الحجوزات»
/// (READY, to cancel); otherwise «سجل العمليات» with a status filter.
class ReservationsSection extends StatefulWidget {
  final PointsStoreRepository repository;
  final bool waitingOnly;

  const ReservationsSection({
    super.key,
    required this.repository,
    this.waitingOnly = false,
  });

  @override
  State<ReservationsSection> createState() => ReservationsSectionState();
}

class ReservationsSectionState extends State<ReservationsSection> {
  late final ReservationsController controller = ReservationsController(
    widget.repository,
    fixedStatus: widget.waitingOnly ? ReservationStatus.ready : null,
  )..load();
  final search = TextEditingController();

  Future<void> refresh() => controller.load();

  @override
  void dispose() {
    search.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> _cancel(RewardReservation reservation) async {
    final reason = await showCancelReservationDialog(
      context,
      productName: reservation.productName,
    );
    if (reason == null || !mounted) return;
    final failure = await controller.cancel(reservation.id, reason);
    if (!mounted || failure == PointsStoreFailure.ignored) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (failure == null) {
      showAdminSnack(context, PointsStoreStrings.cancelled);
    } else {
      showAdminSnack(context, PointsStoreStrings.failure(failure), error: true);
      // The reservation changed on the server: show it as it is now.
      await controller.load();
    }
  }

  Widget _filters() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        for (final entry in <(ReservationStatus?, String)>[
          (null, PointsStoreStrings.filterAll),
          (ReservationStatus.ready, PointsStoreStrings.statusReady),
          (ReservationStatus.delivered, PointsStoreStrings.statusDelivered),
          (ReservationStatus.expired, PointsStoreStrings.statusExpired),
          (ReservationStatus.cancelled, PointsStoreStrings.statusCancelled),
        ])
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: ChoiceChip(
              key: Key('reward-filter-${entry.$1?.name ?? 'all'}'),
              label: Text(entry.$2),
              selected: controller.filter == entry.$1,
              showCheckmark: false,
              onSelected: (_) => controller.setFilter(entry.$1),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            key: const Key('reward-search'),
            controller: search,
            textInputAction: TextInputAction.search,
            onSubmitted: controller.setSearch,
            decoration: InputDecoration(
              hintText: PointsStoreStrings.search,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: controller.search.isEmpty
                  ? null
                  : IconButton(
                      key: const Key('reward-search-clear'),
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        search.clear();
                        controller.setSearch('');
                      },
                    ),
            ),
          ),
        ),
        if (!widget.waitingOnly) _filters(),
        if (controller.busy) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: PointsStoreStateView(
            loading: controller.loading,
            failed: controller.failed,
            failure: controller.failure,
            empty: controller.items.isEmpty,
            emptyText: widget.waitingOnly
                ? PointsStoreStrings.reservationsEmpty
                : PointsStoreStrings.logEmpty,
            onRetry: () => controller.load(),
            builder: () => RefreshIndicator(
              onRefresh: controller.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                children: [
                  for (final reservation in controller.items)
                    ReservationTile(
                      reservation: reservation,
                      enabled: !controller.busy,
                      onCancel: () => _cancel(reservation),
                    ),
                  PointsStoreLoadMore(
                    visible: controller.hasMore || controller.loadingMore,
                    loading: controller.loadingMore,
                    onPressed: controller.loadMore,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
