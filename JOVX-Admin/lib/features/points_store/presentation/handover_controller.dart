import '../domain/points_store.dart';
import 'points_store_controller_base.dart';

/// The hand-over: scan a member, then confirm each reservation he collects.
/// Several can be delivered from one scan (valid 5 minutes).
class HandoverController extends PointsStoreController {
  final PointsStoreRepository repository;
  HandoverController(this.repository);

  PickupScan? scan;
  final Set<String> deliveredIds = {};
  final Set<String> delivering = {};
  bool scanning = false;

  /// The last refusal, shown inline; cleared by the next action.
  PointsStoreFailure? failure;

  bool get hasScan => scan != null;

  /// Reads a code. The previous member is dropped as soon as a new scan
  /// starts, so a refusal leaves the idle view with its message and never the
  /// earlier member's reservations.
  Future<void> readCode(String code) async {
    if (scanning) return;
    scanning = true;
    scan = null;
    deliveredIds.clear();
    delivering.clear();
    failure = null;
    notify();
    try {
      failure = await guard(() async {
        scan = await repository.scan(code.trim());
      });
    } finally {
      scanning = false;
      notify();
    }
  }

  /// Confirms one reservation of the current scan. A refusal that belongs to
  /// an earlier scan (staff scanned again meanwhile) never touches the new one.
  Future<PointsStoreFailure?> deliver(String reservationId) async {
    final current = scan;
    if (current == null || delivering.contains(reservationId)) {
      return PointsStoreFailure.ignored;
    }
    delivering.add(reservationId);
    notify();
    try {
      final result = await guard(() async {
        await repository.deliver(current.id, reservationId);
      });
      if (!identical(scan, current)) return result;
      if (result == null || result == PointsStoreFailure.alreadyDelivered) {
        deliveredIds.add(reservationId);
      } else if (result == PointsStoreFailure.scanExpired ||
          result == PointsStoreFailure.scanNotFound) {
        // An expired scan cannot deliver anything more: start over.
        scan = null;
        failure = result;
      }
      return result;
    } finally {
      delivering.remove(reservationId);
      notify();
    }
  }

  void reset() {
    scan = null;
    failure = null;
    deliveredIds.clear();
    notify();
  }
}
