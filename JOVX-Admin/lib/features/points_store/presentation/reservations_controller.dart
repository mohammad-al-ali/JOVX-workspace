import '../domain/points_store.dart';
import 'points_store_controller_base.dart';

/// Reservations read from the operations log. With a fixed [status] it is the
/// list waiting for pickup; with null, the log filtered by [filter].
class ReservationsController extends PointsStoreController
    with PagedLoading<RewardReservation> {
  final PointsStoreRepository repository;

  /// Always this status when set (the «الحجوزات» list).
  final ReservationStatus? fixedStatus;

  ReservationsController(this.repository, {this.fixedStatus});

  /// The log's status filter; null shows every status.
  ReservationStatus? filter;
  String search = '';
  bool busy = false;

  ReservationStatus? get status => fixedStatus ?? filter;

  @override
  Future<PointsStorePage<RewardReservation>> fetchPage(int offset) =>
      repository.reservations(status: status, search: search, offset: offset);

  Future<void> setFilter(ReservationStatus? value) {
    filter = value;
    return load(reset: true);
  }

  Future<void> setSearch(String value) {
    search = value.trim();
    return load(reset: true);
  }

  /// Cancels a READY reservation; the member reads [reason].
  Future<PointsStoreFailure?> cancel(String id, String reason) async {
    if (busy) return PointsStoreFailure.ignored;
    busy = true;
    notify();
    try {
      return await guard(() async {
        final updated = await repository.cancel(id, reason.trim());
        // A list of ready ones drops it; the log shows its new state.
        items = List.unmodifiable([
          for (final r in items)
            if (r.id != id) r else if (fixedStatus == null) updated,
        ]);
        if (fixedStatus != null && total > 0) total -= 1;
      });
    } finally {
      busy = false;
      notify();
    }
  }
}
