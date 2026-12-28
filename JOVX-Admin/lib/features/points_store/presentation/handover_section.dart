import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_widgets.dart';
import '../../cards/card_scan.dart';
import '../domain/points_store.dart';
import 'handover_controller.dart';
import 'points_store_strings.dart';

/// Opens the camera and returns what it read; tests pass their own.
typedef PointsStoreCodeReader = Future<String?> Function(BuildContext context);

/// «التسليم»: scan the card holder's code, then confirm each reservation he
/// collects. This screen lives only inside the points store tab.
class HandoverSection extends StatefulWidget {
  final PointsStoreRepository repository;
  final PointsStoreCodeReader readCode;

  const HandoverSection({
    super.key,
    required this.repository,
    this.readCode = scanCardCode,
  });

  @override
  State<HandoverSection> createState() => _HandoverSectionState();
}

class _HandoverSectionState extends State<HandoverSection> {
  late final HandoverController controller = HandoverController(
    widget.repository,
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await widget.readCode(context);
    if (code == null || code.trim().isEmpty || !mounted) return;
    await controller.readCode(code);
  }

  Future<void> _deliver(PickupReservation reservation) async {
    final ok = await confirmAdmin(
      context,
      title: PointsStoreStrings.deliverTitle,
      body: PointsStoreStrings.deliverBody(reservation.productName),
      confirm: PointsStoreStrings.deliver,
    );
    if (!ok || !mounted) return;
    final failure = await controller.deliver(reservation.id);
    if (!mounted || failure == PointsStoreFailure.ignored) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (failure == null) {
      showAdminSnack(context, PointsStoreStrings.deliveredDone);
    } else {
      showAdminSnack(context, PointsStoreStrings.failure(failure), error: true);
    }
  }

  Widget _scanButton(String label) => FilledButton.icon(
    key: const Key('reward-handover-scan'),
    onPressed: controller.scanning ? null : _scan,
    icon: const Icon(Icons.qr_code_scanner),
    label: Text(label),
  );

  /// Before a scan: what to do, and the one button that does it.
  Widget _idle() => ListView(
    padding: const EdgeInsets.all(AdminSpace.md),
    children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(AdminSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: AdminPalette.greenSoft,
                child: Icon(
                  Icons.qr_code_scanner,
                  size: 30,
                  color: AdminPalette.forest,
                ),
              ),
              const SizedBox(height: AdminSpace.sm),
              const Text(
                PointsStoreStrings.scanHint,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AdminSpace.md),
              if (controller.failure != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    PointsStoreStrings.failure(controller.failure!),
                    key: const Key('reward-handover-error'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AdminPalette.danger),
                  ),
                ),
              if (controller.scanning)
                const LinearProgressIndicator(minHeight: 2),
              _scanButton(PointsStoreStrings.scanButton),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _scanned(PickupScan scan) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Card(
        child: ListTile(
          key: const Key('reward-handover-member'),
          leading: const Icon(Icons.person_outline),
          title: Text(
            scan.member.name,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            [
              if ((scan.member.memberNumber ?? '').isNotEmpty)
                PointsStoreStrings.numberOf(scan.member.memberNumber!),
              PointsStoreStrings.cardOf(scan.member.maskedCard),
              PointsStoreStrings.scanValidUntil(
                dateTimeText(scan.expiresAt).split(' ').last,
              ),
            ].join('\n'),
          ),
        ),
      ),
      const SizedBox(height: 8),
      if (scan.reservations.isEmpty)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(PointsStoreStrings.noReady),
        ),
      for (final reservation in scan.reservations) _row(reservation),
      const SizedBox(height: 12),
      _scanButton(PointsStoreStrings.scanAgain),
    ],
  );

  Widget _row(PickupReservation reservation) {
    final done = controller.deliveredIds.contains(reservation.id);
    final busy = controller.delivering.contains(reservation.id);
    return Card(
      key: Key('reward-handover-${reservation.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reservation.productName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${PointsStoreStrings.priceOf(reservation.pointsPaid)} · '
                    '${reservation.pickupPlace}',
                    style: const TextStyle(color: AdminPalette.muted),
                  ),
                  Text(
                    PointsStoreStrings.lastDayOf(reservation.lastDay),
                    style: const TextStyle(color: AdminPalette.muted),
                  ),
                ],
              ),
            ),
            if (done)
              const Chip(
                avatar: Icon(Icons.check_circle, color: AdminPalette.success),
                label: Text(PointsStoreStrings.delivered),
              )
            else
              FilledButton(
                key: Key('reward-deliver-${reservation.id}'),
                onPressed: busy ? null : () => _deliver(reservation),
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(PointsStoreStrings.deliver),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final scan = controller.scan;
      return scan == null ? _idle() : _scanned(scan);
    },
  );
}
