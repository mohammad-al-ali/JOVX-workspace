import 'package:flutter/foundation.dart';

import '../../partner_registration/domain/partner_registration.dart';
import '../domain/partners_list.dart';

/// The partners list: search, status filter, paging, and the activation of a
/// PENDING partner. Only the newest answer is kept.
class PartnersListController extends ChangeNotifier {
  PartnersListController(this.repository, this.registration, {this.pageSize = 25});

  final PartnersListRepository repository;
  final PartnerRegistrationRepository registration;
  final int pageSize;

  List<ListedPartner> items = const [];
  bool loading = false;
  bool hasMore = false;
  PartnersListFailure? failure;
  PartnerStatus? status;
  String query = '';
  int page = 1;

  final _activating = <String>{};
  int _revision = 0;
  bool _disposed = false;

  bool isActivating(String id) => _activating.contains(id);

  Future<void> load({bool resetPage = false}) async {
    if (resetPage) page = 1;
    final revision = ++_revision;
    loading = true;
    failure = null;
    _notify();
    try {
      final result = await repository.page(
        query: query,
        status: status,
        offset: (page - 1) * pageSize,
        limit: pageSize,
      );
      if (revision != _revision) return;
      items = result.items;
      hasMore = result.hasMore;
    } on PartnersListException catch (error) {
      if (revision != _revision) return;
      items = const [];
      hasMore = false;
      failure = error.reason;
    } catch (_) {
      if (revision != _revision) return;
      items = const [];
      hasMore = false;
      failure = PartnersListFailure.unknown;
    } finally {
      if (revision == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  /// The search text changed but its request has not started yet (typing
  /// pause): drop what an earlier request may still bring and show progress.
  void searchPending() {
    _revision++;
    items = const [];
    failure = null;
    loading = true;
    _notify();
  }

  Future<void> search(String text) {
    query = text.trim();
    // The old rows belong to the old query.
    items = const [];
    return load(resetPage: true);
  }

  Future<void> filterByStatus(PartnerStatus? next) {
    if (next == status) return Future.value();
    status = next;
    return load(resetPage: true);
  }

  Future<void> nextPage() {
    if (!hasMore || loading) return Future.value();
    page++;
    return load();
  }

  Future<void> previousPage() {
    if (page <= 1 || loading) return Future.value();
    page--;
    return load();
  }

  /// Activates a PENDING partner. Safe to call twice: a call while one runs, or
  /// for a partner already shown as active, does nothing and succeeds. The
  /// server treats an already active partner as done as well. Returns null on
  /// success, else why it failed.
  Future<PartnerRegistrationFailure?> activate(String partnerId) async {
    if (_activating.contains(partnerId)) return null;
    final row = items.where((p) => p.id == partnerId).firstOrNull;
    if (row != null && row.status == PartnerStatus.active) return null;
    _activating.add(partnerId);
    _notify();
    try {
      await registration.activate(partnerId);
    } on PartnerRegistrationException catch (error) {
      return error.reason;
    } catch (_) {
      return PartnerRegistrationFailure.unknown;
    } finally {
      _activating.remove(partnerId);
    }
    // Show it right away, then let the server's list decide what stays
    // (a "pending" filter no longer holds it).
    items = [for (final p in items) p.id == partnerId ? p.withStatus(PartnerStatus.active) : p];
    _notify();
    await load();
    return null;
  }

  /// A saved contact phone shows in its row at once (null: cleared).
  void contactPhoneChanged(String partnerId, String? phone) {
    items = [for (final p in items) p.id == partnerId ? p.withContactPhone(phone) : p];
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
