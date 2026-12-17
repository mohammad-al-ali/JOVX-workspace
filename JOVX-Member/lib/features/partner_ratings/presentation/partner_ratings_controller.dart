import 'dart:async';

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

  /// The server does not offer this partner's ratings; asking again will not help.
  bool partnerUnavailable = false;

  /// The server answered at least once.
  bool loaded = false;

  bool loadingMore = false;
  bool loadMoreFailed = false;

  PartnerRatingSummary summary = PartnerRatingSummary.empty;
  List<PartnerRatingItem> items = const [];

  /// The member's own rating; null when there is none or nobody is signed in.
  MyPartnerRating? mine;

  /// The own rating could not be read (not: nobody is signed in) or was not
  /// asked for ([load] with `withMine: false`, a visitor), so [mine] being null
  /// does not mean there is none. [retryMine] asks again.
  bool mineLoadFailed = false;

  List<RatingReason> reasons = const [];
  bool reasonsLoading = false;
  bool reasonsFailed = false;
  bool _reasonsLoaded = false;

  /// The server's list of reasons is known (it may be empty).
  bool get reasonsLoaded => _reasonsLoaded;

  bool submitting = false;

  /// The code of the last failed [submit]; null after a success or [clearSubmitError].
  String? submitErrorCode;

  bool _exhausted = false;
  bool _disposed = false;
  Future<void>? _mineRead;

  /// Grows whenever the list restarts, so an older answer is not shown over it.
  int _epoch = 0;

  bool get hasMore => !_exhausted && items.length < summary.count;

  /// Reads the totals and the first page, and the member's own rating beside
  /// them: the public part is shown as soon as it arrives. A visitor has no own
  /// rating: [withMine] `false` does not ask for it (it would only answer
  /// AUTH_REQUIRED), and [retryMine] reads it if he signs in on the page.
  Future<void> load({bool withMine = true}) async {
    if (loading) return;
    loading = true;
    loadFailed = false;
    _notify();
    final epoch = ++_epoch;
    if (!withMine) mineLoadFailed = true;
    final own = withMine ? retryMine(force: true) : Future<void>.value();
    try {
      final page = await repository.loadRatings(partnerId, offset: 0, limit: pageSize);
      if (epoch == _epoch) _showFirst(page);
    } catch (error) {
      if (epoch == _epoch) {
        partnerUnavailable = error is JovxApiException && error.code == 'PARTNER_NOT_FOUND';
        loadFailed = !loaded;
      }
    } finally {
      loading = false;
      _notify();
    }
    await own;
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

  /// Reads the own rating again when the last read failed ([force]: in any
  /// case). Never throws; calls made while one is running share it.
  Future<void> retryMine({bool force = false}) {
    if (!force && !mineLoadFailed) return Future<void>.value();
    return _mineRead ??= _loadMine().whenComplete(() => _mineRead = null);
  }

  /// Reads the reasons once; a failed read can be repeated.
  Future<void> loadReasons() async {
    if (_reasonsLoaded || reasonsLoading) return;
    reasonsLoading = true;
    reasonsFailed = false;
    _notify();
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

  /// Sends the member's rating. Returns whether it was saved; [submitErrorCode]
  /// says why not. The totals are read again afterwards without being waited
  /// for, and a failure there is not a failure of the save.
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
      mineLoadFailed = false;
    } on JovxApiException catch (error) {
      submitErrorCode = error.code;
    } catch (_) {
      submitErrorCode = 'REQUEST_FAILED';
    }
    submitting = false;
    _notify();
    if (submitErrorCode != null) return false;
    unawaited(_refreshAfterSave());
    return true;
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
      if (epoch != _epoch) return;
      _showFirst(page);
      _notify();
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
    partnerUnavailable = false;
    loadMoreFailed = false;
  }

  Future<void> _loadMine() async {
    try {
      mine = await repository.loadMine(partnerId);
      mineLoadFailed = false;
    } on JovxApiException catch (error) {
      // A guest has no own rating; that is not a failed read.
      mineLoadFailed = error.code != 'AUTH_REQUIRED';
    } catch (_) {
      mineLoadFailed = true;
    }
    _notify();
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
