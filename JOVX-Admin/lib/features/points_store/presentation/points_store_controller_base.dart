import 'package:flutter/foundation.dart';

import '../domain/points_store.dart';

/// Shared by the controllers of the tab: disposal-safe notifying and the
/// failure mapping every action uses. Actions return the refusal, or null.
abstract class PointsStoreController extends ChangeNotifier {
  bool _disposed = false;

  void notify() {
    if (!_disposed) notifyListeners();
  }

  /// Runs [action]; a refusal comes back as the failure.
  Future<PointsStoreFailure?> guard(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on PointsStoreException catch (error) {
      return error.reason;
    } catch (_) {
      return PointsStoreFailure.unknown;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// A list read page by page from the server's newest-first order. Every
/// answer carries the revision it was asked under; an answer that is no longer
/// the latest question (a newer load, a filter change) is dropped.
mixin PagedLoading<T> on PointsStoreController {
  List<T> items = const [];
  int total = 0;
  bool loading = false;
  bool loadingMore = false;
  bool failed = false;

  /// Why the last read failed; null when it did not.
  PointsStoreFailure? failure;
  int _revision = 0;

  Future<PointsStorePage<T>> fetchPage(int offset);

  bool get hasMore => items.length < total;

  /// Reads the first page. With [reset] the rows on screen are dropped first
  /// (the question changed, so the old rows no longer answer it).
  Future<void> load({bool reset = false}) async {
    final revision = ++_revision;
    if (reset) {
      items = const [];
      total = 0;
    }
    loading = true;
    loadingMore = false;
    failed = false;
    failure = null;
    notify();
    try {
      final page = await fetchPage(0);
      if (revision != _revision) return;
      items = List.unmodifiable(page.items);
      total = page.total;
    } catch (error) {
      if (revision != _revision) return;
      failed = true;
      failure = error is PointsStoreException
          ? error.reason
          : PointsStoreFailure.unknown;
    } finally {
      if (revision == _revision) {
        loading = false;
        notify();
      }
    }
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    final revision = _revision;
    loadingMore = true;
    failed = false;
    failure = null;
    notify();
    try {
      final page = await fetchPage(items.length);
      if (revision != _revision) return;
      items = List.unmodifiable([...items, ...page.items]);
      total = page.total;
    } catch (error) {
      if (revision != _revision) return;
      failed = true;
      failure = error is PointsStoreException
          ? error.reason
          : PointsStoreFailure.unknown;
    } finally {
      if (revision == _revision) {
        loadingMore = false;
        notify();
      }
    }
  }
}
