import 'package:flutter/foundation.dart';

import '../domain/renewal_request.dart';
import 'renewal_request_strings.dart';

/// Loads one status of renewal requests (optionally one member's) and reviews
/// them. Every rule is the server's; this only tracks the screen state.
class RenewalReviewController extends ChangeNotifier {
  RenewalReviewController(this.repository, {this.memberNumber, bool historyOnly = false})
      : status = historyOnly ? RenewalRequestStatus.approved : RenewalRequestStatus.pending;

  final RenewalRequestRepository repository;
  final String? memberNumber;
  RenewalRequestStatus status;
  List<RenewalRequestRow> rows = const [];
  bool loading = false, busy = false, hasMore = false;
  String error = '';
  bool _disposed = false;

  Future<void> load({bool more = false}) async {
    if (busy || loading) return;
    loading = true;
    error = '';
    _notify();
    try {
      final page = await repository.list(status: status, memberNumber: memberNumber, offset: more ? rows.length : 0);
      rows = [if (more) ...rows, ...page.items];
      hasMore = page.hasMore;
    } on RenewalRequestException catch (e) {
      error = e.code == 'NETWORK_UNAVAILABLE' || e.code == 'FORBIDDEN'
          ? RenewalRequestStrings.error(e.code)
          : RenewalRequestStrings.loadFailed;
    } catch (_) {
      error = RenewalRequestStrings.loadFailed;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> show(RenewalRequestStatus next) async {
    if (busy || loading || next == status) return;
    status = next;
    rows = const [];
    hasMore = false;
    await load();
  }

  /// Approves (with [method]) or rejects (with [note]); true when done.
  Future<bool> review(RenewalRequestRow row, {required bool approve, RenewalPaymentMethod? method, String note = ''}) async {
    if (busy || loading) return false;
    busy = true;
    error = '';
    _notify();
    var done = false;
    try {
      if (approve) {
        await repository.approve(row.id, method: method ?? RenewalPaymentMethod.cash, reference: note);
      } else {
        await repository.reject(row.id, note: note);
      }
      done = true;
    } on RenewalRequestException catch (e) {
      error = RenewalRequestStrings.error(e.code);
    } catch (_) {
      error = RenewalRequestStrings.error('');
    } finally {
      busy = false;
      _notify();
    }
    if (done) await load();
    return done;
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
