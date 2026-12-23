import 'package:flutter/foundation.dart';

import '../domain/partner_logo_review.dart';

/// The logos waiting for administration and the decision on each. Every decision is sent, then
/// the list is read again, so the screen only shows what the server holds.
class LogoReviewController extends ChangeNotifier {
  LogoReviewController(this.repository);

  final LogoReviewRepository repository;

  List<PendingLogo> items = const [];
  bool loading = false;
  LogoReviewFailure? loadFailure;

  /// Keys of the logos with a decision on its way.
  final Set<String> busy = {};
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    loadFailure = null;
    _notify();
    try {
      items = await repository.pending();
    } on LogoReviewException catch (error) {
      loadFailure = error.reason;
    } catch (_) {
      loadFailure = LogoReviewFailure.unknown;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Returns the refusal, or null when decided. A logo that is no longer waiting (decided by
  /// someone else) refreshes the list too, so it disappears.
  Future<LogoReviewFailure?> approve(PendingLogo logo) =>
      _decide(logo, () => repository.approve(logo.partnerId, logo.storeId));

  Future<LogoReviewFailure?> reject(PendingLogo logo, String reason) =>
      _decide(logo, () => repository.reject(logo.partnerId, logo.storeId, reason));

  Future<LogoReviewFailure?> _decide(PendingLogo logo, Future<void> Function() send) async {
    if (!busy.add(logo.key)) return null;
    _notify();
    LogoReviewFailure? failure;
    try {
      await send();
    } on LogoReviewException catch (error) {
      failure = error.reason;
    } catch (_) {
      failure = LogoReviewFailure.unknown;
    }
    busy.remove(logo.key);
    if (failure == null || failure == LogoReviewFailure.notPending || failure == LogoReviewFailure.notFound) {
      try {
        items = await repository.pending();
        loadFailure = null;
      } catch (_) {
        // The decision itself went through; a stale list is refreshed by the next pull.
        if (failure == null) items = [for (final i in items) if (i.key != logo.key) i];
      }
    }
    _notify();
    return failure;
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
