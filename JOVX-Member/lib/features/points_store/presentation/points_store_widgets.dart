import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_points_store_strings.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/points_store_repository.dart';

/// `dd/MM/yyyy` of the Damascus day an instant (or a server day) falls on.
String pointsStoreDate(DateTime date) {
  final d = damascusDay(date);
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day/$month/${d.year}';
}

/// The picture of a product or a reservation; a placeholder when it has none.
class PointsStoreImage extends StatelessWidget {
  const PointsStoreImage({super.key, required this.url, this.size = 88});

  final String url;
  final double size;

  static const placeholderKey = Key('points-store-placeholder');

  Widget _placeholder() => const PointsStorePlaceholder();

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(JovxRadii.md),
        child: SizedBox(
          width: size,
          height: size,
          child: url.isEmpty
              ? _placeholder()
              : JovxCachedNetworkImage(
                  url: url,
                  cacheWidth: 320,
                  optimizeSupabase: false,
                  placeholderBuilder: _placeholder,
                  errorBuilder: _placeholder,
                ),
        ),
      );
}

/// What stands for a product with no picture, or one still loading.
class PointsStorePlaceholder extends StatelessWidget {
  const PointsStorePlaceholder({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
        key: PointsStoreImage.placeholderKey,
        color: JovxColors.warmSoft,
        child: Center(child: Icon(Icons.card_giftcard_rounded, size: 34, color: JovxColors.warmAccent)),
      );
}

/// One label and value line with an icon.
class PointsStoreInfoLine extends StatelessWidget {
  const PointsStoreInfoLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: JovxColors.gray),
            const SizedBox(width: 6),
            Expanded(
              child: Text(text, style: const TextStyle(color: JovxColors.charcoal, fontSize: 12.5, height: 1.4)),
            ),
          ],
        ),
      );
}

/// A tinted note box: the viewer's explanation, the pickup rule.
class PointsStoreNote extends StatelessWidget {
  const PointsStoreNote({super.key, required this.text, this.icon = Icons.info_outline_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsetsDirectional.all(12),
        decoration: BoxDecoration(
          color: JovxColors.mintSoft,
          borderRadius: BorderRadius.circular(JovxRadii.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: JovxColors.evergreen),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: const TextStyle(color: JovxColors.evergreen, fontSize: 12.5, height: 1.5)),
            ),
          ],
        ),
      );
}

/// The state label of a reservation.
class ReservationStatusPill extends StatelessWidget {
  const ReservationStatusPill({super.key, required this.status});

  final RewardReservationStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, kind) = switch (status) {
      RewardReservationStatus.ready => (JovxPointsStoreStrings.statusReady, JovxStatusKind.success),
      RewardReservationStatus.delivered => (JovxPointsStoreStrings.statusDelivered, JovxStatusKind.neutral),
      RewardReservationStatus.expired => (JovxPointsStoreStrings.statusExpired, JovxStatusKind.warning),
      RewardReservationStatus.cancelled => (JovxPointsStoreStrings.statusCancelled, JovxStatusKind.danger),
      RewardReservationStatus.unknown => (JovxPointsStoreStrings.statusUnknown, JovxStatusKind.neutral),
    };
    return JovxStatusPill(label: label, kind: kind);
  }
}
