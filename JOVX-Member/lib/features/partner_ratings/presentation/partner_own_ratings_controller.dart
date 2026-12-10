import 'package:flutter/foundation.dart';

import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_own_ratings_repository.dart';
import '../domain/partner_ratings_repository.dart';

/// Why the partner's own ratings could not be read.
enum PartnerOwnRatingsFailure {
  /// No partner session, or it ended.
  signedOut,

  /// The account may not read the partner's ratings.
  forbidden,

  /// The server does not know the signed-in partner.
  partnerNotFound,
  network,
  other,
}

/// State of the "my ratings" card: the totals and the pages shown so far.
class PartnerOwnRatingsController extends ChangeNotifier {
  PartnerOwnRatingsController({required this.repository, this.pageSize = 20});

  final PartnerOwnRatingsRepository repository;
  final int pageSize;

  /// The first page is being read.
  bool loading = false;

  /// The server answered at least once.
  bool loaded = false;

  /// Why the last first-page read failed; null after a success. While
  /// [loaded] the earlier answer stays on screen.
  PartnerOwnRatingsFailure? failure;

  bool loadingMore = false;
  bool loadMoreFailed = false;

  PartnerRatingSummary summary = PartnerRatingSummary.empty;
  List<PartnerRatingItem> items = const [];

  bool _exhausted = false;
  bool _disposed = false;

  /// Grows whenever the list restarts, so an older answer is not shown over it.
  int _epoch = 0;

  bool get hasMore => loaded && !_exhausted && items.length < summary.count;

  /// Reads the totals and the first page. Also the retry after a failure.
  Future<void> load() async {
    if (loading) return;
    loading = true;
    failure = null;
    _notify();
    final epoch = ++_epoch;
    try {
      final page = await repository.loadOwnRatings(offset: 0, limit: pageSize);
      if (epoch == _epoch) {
        summary = page.summary;
        items = page.items;
        _exhausted = false;
        loaded = true;
        loadMoreFailed = false;
      }
    } catch (error) {
      if (epoch == _epoch) failure = failureOf(error);
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Appends the next page. A failure keeps what is shown.
  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    loadingMore = true;
    loadMoreFailed = false;
    _notify();
    final epoch = _epoch;
    try {
      final page = await repository.loadOwnRatings(offset: items.length, limit: pageSize);
      if (epoch != _epoch) return;
      summary = page.summary;
      items = [...items, ...page.items];
      // An empty page ends the list even when the count says otherwise.
      _exhausted = page.items.isEmpty;
    } catch (_) {
      if (epoch == _epoch) loadMoreFailed = true;
    } finally {
      loadingMore = false;
      _notify();
    }
  }

  @visibleForTesting
  static PartnerOwnRatingsFailure failureOf(Object error) {
    if (error is! JovxApiException) return PartnerOwnRatingsFailure.other;
    if (error.code == 'AUTH_REQUIRED' || error.status == 401) return PartnerOwnRatingsFailure.signedOut;
    if (error.status == 403) return PartnerOwnRatingsFailure.forbidden;
    return switch (error.code) {
      'PARTNER_NOT_FOUND' => PartnerOwnRatingsFailure.partnerNotFound,
      'NETWORK_ERROR' || 'NETWORK_TIMEOUT' => PartnerOwnRatingsFailure.network,
      _ => PartnerOwnRatingsFailure.other,
    };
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
