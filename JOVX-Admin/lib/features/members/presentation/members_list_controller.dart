import 'package:flutter/foundation.dart';

import '../domain/member_directory.dart';

/// The chips above the list. They only choose which of the loaded rows are
/// shown; the server knows nothing about them.
enum MemberFilter { all, active, expired, cardSuspended }

/// The staff list of members: one search at a time, the newest answer wins.
class MembersListController extends ChangeNotifier {
  MembersListController(this.repository);

  final MemberDirectoryRepository repository;

  List<MemberRow> rows = const [];
  MemberFilter filter = MemberFilter.all;
  bool loading = false;

  /// Why the last load failed; null when it did not.
  MemberDirectoryFailure? failure;

  String? _loadedQuery;
  int _revision = 0;
  bool _disposed = false;

  /// The loaded rows the chosen chip keeps.
  List<MemberRow> get visible => switch (filter) {
    MemberFilter.all => rows,
    MemberFilter.active => [
      for (final row in rows)
        if (row.state == MembershipState.active) row,
    ],
    MemberFilter.expired => [
      for (final row in rows)
        if (row.state == MembershipState.expired) row,
    ],
    MemberFilter.cardSuspended => [
      for (final row in rows)
        if (row.cardStatus == MemberCardStatus.suspended) row,
    ],
  };

  Future<void> load(String query) async {
    final request = ++_revision;
    final typed = query.trim();
    loading = true;
    failure = null;
    // Rows of another search are never shown as the answer to this one.
    if (_loadedQuery != typed) rows = const [];
    _notify();
    try {
      final found = await repository.search(typed);
      if (request != _revision) return;
      rows = found;
      _loadedQuery = typed;
    } on MemberDirectoryException catch (error) {
      if (request == _revision) failure = error.reason;
    } catch (_) {
      if (request == _revision) failure = MemberDirectoryFailure.unknown;
    } finally {
      if (request == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  /// The search text changed: what is on screen no longer answers it, and an
  /// answer still on its way is dropped.
  void typing() {
    _revision++;
    loading = true;
    failure = null;
    rows = const [];
    _loadedQuery = null;
    _notify();
  }

  void show(MemberFilter next) {
    if (next == filter) return;
    filter = next;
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
