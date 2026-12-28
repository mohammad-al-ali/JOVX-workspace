import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_utils.dart';
import '../domain/points_store.dart';
import 'points_store_strings.dart';
import 'points_store_widgets.dart';

/// One reservation: product, member, state and, when still READY, the cancel
/// action. Dates are Damascus time.
class ReservationTile extends StatelessWidget {
  final RewardReservation reservation;
  final bool enabled;
  final VoidCallback onCancel;

  const ReservationTile({
    super.key,
    required this.reservation,
    required this.enabled,
    required this.onCancel,
  });

  static Color _color(ReservationStatus status) => switch (status) {
    ReservationStatus.ready => AdminPalette.info,
    ReservationStatus.delivered => AdminPalette.success,
    ReservationStatus.expired => AdminPalette.warning,
    ReservationStatus.cancelled => AdminPalette.danger,
    ReservationStatus.unknown => AdminPalette.muted,
  };

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final member = (r.memberName ?? '').isEmpty
        ? PointsStoreStrings.unknownMember
        : r.memberNumber == null || r.memberNumber!.isEmpty
        ? r.memberName!
        : '${r.memberName} · ${r.memberNumber}';
    final lines = <String>[
      member,
      '${PointsStoreStrings.priceOf(r.pointsPaid)} · ${r.pickupPlace}',
      PointsStoreStrings.reservedAtOf(dateTimeText(r.reservedAt)),
      PointsStoreStrings.lastDayOf(r.lastDay),
      if (r.deliveredAt != null)
        PointsStoreStrings.deliveredOf(
          dateTimeText(r.deliveredAt),
          r.deliveredByName,
        ),
      if (r.expiredAt != null)
        PointsStoreStrings.expiredOf(dateTimeText(r.expiredAt)),
      if (r.cancelledAt != null)
        PointsStoreStrings.cancelledOf(
          dateTimeText(r.cancelledAt),
          r.cancelledByName,
        ),
      if ((r.cancelReason ?? '').isNotEmpty)
        PointsStoreStrings.reasonOf(r.cancelReason!),
    ];
    return Card(
      key: Key('reward-reservation-${r.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              radius: 22,
              backgroundColor: AdminPalette.greenSoft,
              child: Icon(Icons.redeem_outlined, color: AdminPalette.forest),
            ),
            const SizedBox(width: AdminSpace.sm),
            Expanded(
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.productName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                PointsStoreBadge(
                  PointsStoreStrings.statusOf(r.status),
                  color: _color(r.status),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final line in lines)
              Text(line, style: const TextStyle(color: AdminPalette.muted)),
            if (r.ready)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: Key('reward-reservation-cancel-${r.id}'),
                  onPressed: enabled ? onCancel : null,
                  child: const Text(
                    PointsStoreStrings.cancelReservation,
                    style: TextStyle(color: AdminPalette.danger),
                  ),
                ),
              ),
          ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
