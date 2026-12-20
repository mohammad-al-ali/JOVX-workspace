import 'package:flutter/foundation.dart';

import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/pending_reservation_requests.dart';
import '../domain/points_store_repository.dart';

/// State of «حجوزاتي»: the card holder's reservations, newest first.
class MyReservationsController extends ChangeNotifier {
  MyReservationsController({required this.repository, this.pageSize = 20, PendingReservationRequests? pending})
      : pending = pending ?? PendingReservationRequests.shared;

  /// Attempts shown here as reservations are no longer pending.
  final PendingReservationRequests pending;

  final PointsStoreRepository repository;
  final int pageSize;

  bool loading = true;
  bool refreshing = false;
  bool loadingMore = false;
  String? loadError;
  String? moreError;
  bool hasMore = false;
  List<RewardReservation> reservations = const [];

  bool _disposed = false;
  int _loads = 0;

  Future<void> load({bool refresh = false}) async {
    final mine = ++_loads;
    if (refresh && reservations.isNotEmpty) {
      refreshing = true;
    } else {
      loading = true;
    }
    loadError = null;
    _notify();
    try {
      final page = await repository.myReservations(limit: pageSize);
      if (mine != _loads) return;
      reservations = page.items;
      pending.settle(page.items);
      hasMore = page.hasMore;
      moreError = null;
    } on JovxApiException catch (e) {
      if (mine == _loads) loadError = e.code;
    } catch (_) {
      if (mine == _loads) loadError = 'REQUEST_FAILED';
    } finally {
      if (mine == _loads) {
        loading = false;
        refreshing = false;
        _notify();
      }
    }
  }

  Future<void> loadMore() async {
    if (loadingMore || !hasMore || loading) return;
    final mine = _loads;
    loadingMore = true;
    moreError = null;
    _notify();
    try {
      final page = await repository.myReservations(offset: reservations.length, limit: pageSize);
      if (mine != _loads) return;
      final known = {for (final r in reservations) r.id};
      reservations = [...reservations, for (final r in page.items) if (!known.contains(r.id)) r];
      hasMore = page.hasMore;
    } on JovxApiException catch (e) {
      if (mine == _loads) moreError = e.code;
    } catch (_) {
      if (mine == _loads) moreError = 'REQUEST_FAILED';
    } finally {
      loadingMore = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
