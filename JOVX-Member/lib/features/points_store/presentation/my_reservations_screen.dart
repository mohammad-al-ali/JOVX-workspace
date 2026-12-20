import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_points_store_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../data/api_points_store_repository.dart';
import '../domain/points_store_repository.dart';
import 'my_reservations_controller.dart';
import 'points_store_widgets.dart';

/// «حجوزاتي»: the card holder's reservations with their state, the last day to
/// collect and, for a cancelled one, the reason administration wrote.
class MyReservationsScreen extends StatefulWidget {
  const MyReservationsScreen({super.key, this.repository, this.reservations});

  final PointsStoreRepository? repository;
  final MyReservationsController? reservations;

  @override
  State<MyReservationsScreen> createState() => _MyReservationsScreenState();
}

class _MyReservationsScreenState extends State<MyReservationsScreen> {
  late final MyReservationsController _list = widget.reservations ??
      MyReservationsController(repository: widget.repository ?? pointsStoreRepositoryFactory());
  late final bool _owns = widget.reservations == null;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.extentAfter < 400) _list.loadMore();
    });
    _list.load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    if (_owns) _list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const JovxMemberBar(title: JovxPointsStoreStrings.myReservations),
      body: ListenableBuilder(listenable: _list, builder: (context, _) => _body()),
    );
  }

  Widget _body() {
    final list = _list;
    if (list.loading) {
      return const Padding(
        padding: EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            JovxSkeletonBar(height: 130, radius: 20),
            SizedBox(height: 10),
            JovxSkeletonBar(height: 130, radius: 20),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => list.load(refresh: true),
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (list.refreshing) const LinearProgressIndicator(),
          if (list.loadError != null && list.reservations.isEmpty)
            JovxErrorState(
              key: const Key('reservations-error'),
              title: JovxPointsStoreStrings.reservationsLoadFailedTitle,
              message: JovxPointsStoreStrings.loadError(list.loadError!),
              retryLabel: JovxPointsStoreStrings.retry,
              onRetry: () => list.load(),
            )
          else if (list.reservations.isEmpty)
            const JovxEmptyState(
              key: Key('reservations-empty'),
              icon: Icons.inventory_2_outlined,
              title: JovxPointsStoreStrings.reservationsEmptyTitle,
              subtitle: JovxPointsStoreStrings.reservationsEmptyBody,
            )
          else ...[
            const PointsStoreNote(key: Key('reservations-pickup-note'), text: JovxPointsStoreStrings.pickupNote),
            const SizedBox(height: JovxSpacing.sm),
            for (final reservation in list.reservations)
              Padding(
                padding: const EdgeInsets.only(bottom: JovxSpacing.sm),
                child: _ReservationCard(key: ValueKey('reservation-${reservation.id}'), reservation: reservation),
              ),
            if (list.loadingMore)
              const Padding(
                padding: EdgeInsets.all(JovxSpacing.md),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (list.moreError != null)
              TextButton(
                key: const Key('reservations-more-retry'),
                onPressed: list.loadMore,
                child: const Text(JovxPointsStoreStrings.moreFailed),
              )
            else if (list.hasMore)
              TextButton(
                key: const Key('reservations-more'),
                onPressed: list.loadMore,
                child: const Text(JovxPointsStoreStrings.loadMore),
              ),
          ],
        ],
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({super.key, required this.reservation});

  final RewardReservation reservation;

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final reason = r.cancelReason;
    final ended = switch (r.status) {
      RewardReservationStatus.delivered when r.deliveredAt != null =>
        JovxPointsStoreStrings.deliveredOn(pointsStoreDate(r.deliveredAt!)),
      RewardReservationStatus.expired =>
        JovxPointsStoreStrings.expiredOn(pointsStoreDate(r.expiredAt ?? r.expiresAt)),
      RewardReservationStatus.cancelled when r.cancelledAt != null =>
        JovxPointsStoreStrings.cancelledOn(pointsStoreDate(r.cancelledAt!)),
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PointsStoreImage(url: r.imageUrl, size: 72),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.productName,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: JovxColors.evergreen),
                ),
                const SizedBox(height: 6),
                ReservationStatusPill(status: r.status),
                PointsStoreInfoLine(
                  icon: Icons.stars_rounded,
                  text: '${JovxPointsStoreStrings.pointsPaid}: ${r.pointsPaid}',
                ),
                PointsStoreInfoLine(
                  icon: Icons.place_outlined,
                  text: '${JovxPointsStoreStrings.pickupPlace}: ${r.pickupPlace}',
                ),
                if (r.status == RewardReservationStatus.ready || r.status == RewardReservationStatus.expired)
                  PointsStoreInfoLine(
                    icon: Icons.event_available_outlined,
                    text: '${JovxPointsStoreStrings.lastDay}: ${pointsStoreDate(r.lastDay)}',
                  ),
                if (ended != null) PointsStoreInfoLine(icon: Icons.history_rounded, text: ended),
                if (reason != null && r.status == RewardReservationStatus.cancelled)
                  PointsStoreInfoLine(icon: Icons.info_outline_rounded, text: JovxPointsStoreStrings.cancelReason(reason)),
                PointsStoreInfoLine(
                  icon: Icons.schedule_outlined,
                  text: JovxPointsStoreStrings.reservedOn(pointsStoreDate(r.reservedAt)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
