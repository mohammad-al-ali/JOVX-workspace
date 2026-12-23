import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/pending_reservation_requests.dart';
import '../domain/points_store_repository.dart';

/// Who is looking at the points store. The server decides who may reserve; this
/// only reflects what the app already knows about the session.
enum PointsStoreAudience {
  /// The card holder: reserves.
  holder,

  /// A family account: sees the products and the holder's balance.
  family,

  /// Not signed in: sees the products only.
  visitor;

  static PointsStoreAudience of(JovxController controller) {
    if (!controller.loggedIn) return visitor;
    return controller.isFamilyAccount ? family : holder;
  }

  bool get canReserve => this == holder;
}

/// What [PointsStoreController.reserve] ended with.
final class ReserveResult {
  const ReserveResult.reserved(RewardReservation this.reservation, {this.earlier = false}) : code = null;
  const ReserveResult.failed(String this.code)
      : reservation = null,
        earlier = false;

  final RewardReservation? reservation;
  final String? code;

  /// True when the server answered with a reservation an earlier attempt made
  /// (a kept request id sent again some time later): not a new one.
  final bool earlier;

  bool get ok => reservation != null;
}

/// State of the points store list and its reservations of products.
class PointsStoreController extends ChangeNotifier {
  PointsStoreController({
    required this.repository,
    this.onReserved,
    this.pageSize = 20,
    Random? random,
    PendingReservationRequests? pending,
    DateTime Function()? clock,
  })  : _random = random ?? Random.secure(),
        pending = pending ?? PendingReservationRequests.shared,
        _clock = clock ?? DateTime.now;

  /// The request ids of unanswered attempts; they outlive this controller.
  final PendingReservationRequests pending;
  final DateTime Function() _clock;

  /// A kept id sent again after this long is shown as the earlier reservation.
  static const earlierAfter = Duration(minutes: 2);

  final PointsStoreRepository repository;

  /// Called after a reservation, to bring the balance up to date.
  final Future<void> Function()? onReserved;
  final int pageSize;
  final Random _random;

  bool loading = true;
  bool refreshing = false;
  bool loadingMore = false;

  /// Server code of the last failed first-page load; null when it worked.
  String? loadError;

  /// Server code of the last failed "more" load.
  String? moreError;
  bool hasMore = false;
  List<PointsStoreProduct> products = const [];

  /// The product being reserved now; null when none is. Guards a double tap.
  String? reservingId;

  bool _disposed = false;
  int _loads = 0;

  Future<void> load({bool refresh = false}) async {
    final mine = ++_loads;
    if (refresh && products.isNotEmpty) {
      refreshing = true;
    } else {
      loading = true;
    }
    loadError = null;
    _notify();
    try {
      final page = await repository.products(limit: pageSize);
      if (mine != _loads) return;
      products = page.items;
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
      final page = await repository.products(offset: products.length, limit: pageSize);
      if (mine != _loads) return;
      final known = {for (final p in products) p.id};
      products = [...products, for (final p in page.items) if (!known.contains(p.id)) p];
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

  /// Reserves one piece of [product]. A second call while one runs is refused
  /// with `BUSY`. A retry of the same product after an answer was lost reuses
  /// the request id, so the server returns the first reservation instead of
  /// taking points twice.
  Future<ReserveResult> reserve(PointsStoreProduct product) async {
    if (reservingId != null) return const ReserveResult.failed('BUSY');
    final tapped = _clock();
    final attempt = pending.obtain(product.id, _newId);
    reservingId = product.id;
    _notify();
    try {
      final reservation = await repository.reserve(requestId: attempt.requestId, productId: product.id);
      pending.drop(product.id);
      unawaited(_refreshAfter());
      final earlier = attempt.retried && tapped.difference(attempt.firstSentAt) > earlierAfter;
      return ReserveResult.reserved(reservation, earlier: earlier);
    } on JovxApiException catch (e) {
      if (!_answerMayBeLost(e)) pending.drop(product.id);
      // The screen was out of date: the piece or the product is gone, or the
      // balance is not what it showed. Bring both up to date.
      if (_staleCodes.contains(e.code)) unawaited(_refreshAfter());
      return ReserveResult.failed(e.code);
    } catch (_) {
      return const ReserveResult.failed('REQUEST_FAILED');
    } finally {
      reservingId = null;
      _notify();
    }
  }

  /// Refusals that mean the list or the balance on screen is out of date. The
  /// term and card checks (`MEMBERSHIP_EXPIRED`, `CARD_NOT_ACTIVE`) touch
  /// neither the stock nor the points, so they refresh nothing.
  static const _staleCodes = {'REWARD_OUT_OF_STOCK', 'REWARD_PRODUCT_NOT_FOUND', 'INSUFFICIENT_POINTS'};

  /// True when the request may have reached the server without its answer
  /// coming back: only then is the id kept for the retry.
  bool _answerMayBeLost(JovxApiException e) =>
      e.code == 'NETWORK_ERROR' ||
      e.code == 'NETWORK_TIMEOUT' ||
      e.code == 'REQUEST_FAILED' ||
      (e.status != null && e.status! >= 500);

  Future<void> _refreshAfter() async {
    // The balance or the stock changed: bring both up to date without a spinner.
    await Future.wait([
      load(refresh: true),
      if (onReserved != null) onReserved!().catchError((_) {}),
    ]);
  }

  String _newId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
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
