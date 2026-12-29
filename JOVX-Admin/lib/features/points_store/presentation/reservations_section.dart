import 'dart:async';

import 'package:flutter/material.dart';

import '../../../widgets/admin_filter_sheet.dart';
import '../../../widgets/admin_search_row.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/points_store.dart';
import 'cancel_reservation_dialog.dart';
import 'points_store_strings.dart';
import 'points_store_widgets.dart';
import 'reservation_tile.dart';
import 'reservations_controller.dart';

/// «الحجوزات»: those waiting for pickup, and behind the sliders button every
/// other status, the whole operations log included.
class ReservationsSection extends StatefulWidget {
  final PointsStoreRepository repository;

  const ReservationsSection({super.key, required this.repository});

  @override
  State<ReservationsSection> createState() => ReservationsSectionState();
}

class ReservationsSectionState extends State<ReservationsSection> {
  late final ReservationsController controller = ReservationsController(
    widget.repository,
  )..load();
  final search = TextEditingController();
  Timer? _debounce;

  static const _filters = <(ReservationStatus?, String)>[
    (ReservationStatus.ready, PointsStoreStrings.filterWaiting),
    (null, PointsStoreStrings.filterLog),
    (ReservationStatus.delivered, PointsStoreStrings.statusDelivered),
    (ReservationStatus.expired, PointsStoreStrings.statusExpired),
    (ReservationStatus.cancelled, PointsStoreStrings.statusCancelled),
  ];

  Future<void> refresh() => controller.load();

  @override
  void dispose() {
    _debounce?.cancel();
    search.dispose();
    controller.dispose();
    super.dispose();
  }

  void _searchChanged(String text) {
    // The clear button of the box follows its text.
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) controller.setSearch(text);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    setState(search.clear);
    controller.setSearch('');
  }

  Future<void> _chooseFilter() async {
    final chosen = await showAdminFilterSheet<ReservationStatus?>(
      context,
      title: PointsStoreStrings.filterReservations,
      current: controller.filter,
      options: [
        for (final (status, label) in _filters)
          (
            value: status,
            label: label,
            key: Key('reward-filter-${status?.name ?? 'all'}'),
          ),
      ],
    );
    if (chosen != null && mounted) await controller.setFilter(chosen.value);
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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final filter = controller.filter;
      final waiting = filter == ReservationStatus.ready;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: AdminSearchRow(
              controller: search,
              hintText: PointsStoreStrings.search,
              clearTooltip: PointsStoreStrings.clearSearch,
              filterTooltip: PointsStoreStrings.filterTooltip,
              onChanged: _searchChanged,
              onClear: _clearSearch,
              filterCount: waiting ? 0 : 1,
              onFilter: _chooseFilter,
            ),
          ),
          if (!waiting)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: InputChip(
                  label: Text(
                    _filters.firstWhere((entry) => entry.$1 == filter).$2,
                  ),
                  onDeleted: () =>
                      controller.setFilter(ReservationStatus.ready),
                ),
              ),
            ),
          if (controller.busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: PointsStoreStateView(
              loading: controller.loading,
              failed: controller.failed,
              failure: controller.failure,
              empty: controller.items.isEmpty,
              emptyText: waiting && controller.search.isEmpty
                  ? PointsStoreStrings.reservationsEmpty
                  : PointsStoreStrings.logEmpty,
              onRetry: () => controller.load(),
              builder: () => RefreshIndicator(
                onRefresh: controller.load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
      );
    },
  );
}
