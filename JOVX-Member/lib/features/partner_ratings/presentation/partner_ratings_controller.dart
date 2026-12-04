import 'package:flutter/foundation.dart';

import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_ratings_repository.dart';

/// State of one partner's ratings: the totals, the pages shown so far, the
/// member's own rating and the sending of a new one.
class PartnerRatingsController extends ChangeNotifier {
  PartnerRatingsController({required this.repository, required this.partnerId, this.pageSize = 20});

  final PartnerRatingsRepository repository;
  final String partnerId;
  final int pageSize;

  /// The first page is being read.
  bool loading = false;

  /// The first page could not be read and nothing is shown.
  bool loadFailed = false;

  /// The server answered at least once.
  bool loaded = false;

  bool loadingMore = false;
  bool loadMoreFailed = false;

  PartnerRatingSummary summary = PartnerRatingSummary.empty;
  List<PartnerRatingItem> items = const [];

  /// The member's own rating; null when there is none or nobody is signed in.
  MyPartnerRating? mine;

  List<RatingReason> reasons = const [];
  bool reasonsLoading = false;
  bool reasonsFailed = false;
  bool _reasonsLoaded = false;

  bool submitting = false;

  /// The code of the last failed [submit]; null after a success or [clearSubmitError].
  String? submitErrorCode;

  bool _exhausted = false;
  bool _disposed = false;

  /// Grows whenever the list restarts, so an older answer is not shown over it.
  int _epoch = 0;

  bool get hasMore => !_exhausted && items.length < summary.count;

  /// Reads the totals, the first page and the member's own rating.
  Future<void> load() async {
    if (loading) return;
    loading = true;
    _notify();
    final epoch = ++_epoch;
    final own = _loadMine();
    try {
      final page = await repository.loadRatings(partnerId, offset: 0, limit: pageSize);
      if (epoch == _epoch) _showFirst(page);
    } catch (_) {
      if (epoch == _epoch) loadFailed = !loaded;
    } finally {
      await own;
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
      final page = await repository.loadRatings(partnerId, offset: items.length, limit: pageSize);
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

  /// Reads the reasons once. Tells listeners only when the answer arrives, so
  /// a form may call it while it is being built.
  Future<void> loadReasons() async {
    if (_reasonsLoaded || reasonsLoading) return;
    reasonsLoading = true;
    reasonsFailed = false;
    try {
      reasons = await repository.loadReasons();
      _reasonsLoaded = true;
    } catch (_) {
      reasonsFailed = true;
    } finally {
      reasonsLoading = false;
      _notify();
    }
  }

  /// Sends the member's rating and, once saved, reads the totals again.
  /// Returns whether it was saved; [submitErrorCode] says why not.
  Future<bool> submit({required int stars, String? reasonId}) async {
    if (submitting) return false;
    submitting = true;
    submitErrorCode = null;
    _notify();
    try {
      mine = await repository.saveMine(
        partnerId,
        stars: stars,
        reasonId: reasonId == null || reasonId.isEmpty ? null : reasonId,
      );
    } on JovxApiException catch (error) {
      submitErrorCode = error.code;
    } catch (_) {
      submitErrorCode = 'REQUEST_FAILED';
    }
    if (submitErrorCode == null) await _refreshAfterSave();
    submitting = false;
    _notify();
    return submitErrorCode == null;
  }

  void clearSubmitError() {
    if (submitErrorCode == null) return;
    submitErrorCode = null;
    _notify();
  }

  Future<void> _refreshAfterSave() async {
    final epoch = ++_epoch;
    try {
      final page = await repository.loadRatings(partnerId, offset: 0, limit: pageSize);
      if (epoch == _epoch) _showFirst(page);
    } catch (_) {
      // The rating is saved; the list shows it on the next load.
    }
  }

  void _showFirst(PartnerRatingsPage page) {
    summary = page.summary;
    items = page.items;
    _exhausted = false;
    loaded = true;
    loadFailed = false;
    loadMoreFailed = false;
  }

  /// A guest, or a failure here, leaves the section without an own rating.
  Future<void> _loadMine() async {
    try {
      mine = await repository.loadMine(partnerId);
    } catch (_) {
      // Keeps what is known.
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
