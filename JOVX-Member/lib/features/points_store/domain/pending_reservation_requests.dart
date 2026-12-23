import '../../../core/storage/session_store.dart';
import 'points_store_repository.dart';

/// One reservation attempt whose answer may have been lost.
final class PendingReservation {
  const PendingReservation({required this.requestId, required this.firstSentAt, required this.retried});

  final String requestId;
  final DateTime firstSentAt;

  /// True when this id was already sent before the current tap.
  final bool retried;
}

/// The request ids of reservations that may have reached the server without
/// their answer coming back, one per product and account.
///
/// The server stores a reservation under its request id for good and answers a
/// repeat of the id with that reservation, whatever its state (a repeat for
/// another product or member is `REQUEST_ID_REUSED`). So an id must outlive the
/// screen: leaving and coming back, or trying another product, must not make a
/// second attempt with a new id for the same piece. An entry goes only when
/// the attempt succeeded, was refused for good, or «حجوزاتي» shows it landed.
///
/// Held in memory for the life of the app; one shared instance serves all screens.
class PendingReservationRequests {
  PendingReservationRequests({String Function()? account, DateTime Function()? clock})
      : _account = account ?? (() => SessionManager.instance.memberIdentity ?? ''),
        _clock = clock ?? DateTime.now;

  static final PendingReservationRequests shared = PendingReservationRequests();

  /// How far before the first send a reservation may be dated and still be this attempt's (clock difference).
  static const clockSkew = Duration(minutes: 5);

  final String Function() _account;
  final DateTime Function() _clock;
  final _entries = <String, PendingReservation>{};

  String _key(String productId) => '${_account()}|$productId';

  /// The attempt for [productId]: the kept one, or a new one with [newId].
  PendingReservation obtain(String productId, String Function() newId) {
    final key = _key(productId);
    final kept = _entries[key];
    if (kept != null) {
      return PendingReservation(requestId: kept.requestId, firstSentAt: kept.firstSentAt, retried: true);
    }
    final fresh = PendingReservation(requestId: newId(), firstSentAt: _clock(), retried: false);
    _entries[key] = fresh;
    return fresh;
  }

  /// The id kept for [productId], if any.
  String? idFor(String productId) => _entries[_key(productId)]?.requestId;

  /// The attempt is over (reserved, or refused for good).
  void drop(String productId) => _entries.remove(_key(productId));

  /// Drops every attempt whose reservation is on [reservations]: it landed, so
  /// the next tap is a new reservation. A reservation counts when it is of the
  /// same product and not older than the first send (less a clock difference).
  void settle(List<RewardReservation> reservations) {
    for (final r in reservations) {
      final key = _key(r.productId);
      final entry = _entries[key];
      if (entry != null && !r.reservedAt.isBefore(entry.firstSentAt.subtract(clockSkew))) {
        _entries.remove(key);
      }
    }
  }
}
