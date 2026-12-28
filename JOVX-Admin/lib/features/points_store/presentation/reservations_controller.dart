import '../domain/points_store.dart';
import 'points_store_controller_base.dart';

/// Reservations: those waiting for pickup by default, and through [filter] the
/// whole operations log.
class ReservationsController extends PointsStoreController
    with PagedLoading<RewardReservation> {
  final PointsStoreRepository repository;

  ReservationsController(this.repository);

  /// The status shown; null shows every status.
  ReservationStatus? filter = ReservationStatus.ready;
  String search = '';
  bool busy = false;

  @override
  Future<PointsStorePage<RewardReservation>> fetchPage(int offset) =>
      repository.reservations(status: filter, search: search, offset: offset);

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
        // A list of one status drops it; «all» shows its new state.
        items = List.unmodifiable([
          for (final r in items)
            if (r.id != id) r else if (filter == null) updated,
        ]);
        if (filter != null && total > 0) total -= 1;
      });
    } finally {
      busy = false;
      notify();
    }
  }
}
