import 'package:flutter/foundation.dart';

import '../domain/member_directory.dart';

/// The staff list of members: one search at a time, the newest answer wins.
/// The server applies both the search text and the filter.
class MembersListController extends ChangeNotifier {
  MembersListController(this.repository);

  final MemberDirectoryRepository repository;

  List<MemberRow> rows = const [];
  MemberFilter filter = MemberFilter.all;
  bool loading = false;

  /// Why the last load failed; null when it did not.
  MemberDirectoryFailure? failure;

  (String, MemberFilter)? _loaded;
  int _revision = 0;
  bool _disposed = false;

  Future<void> load(String query) async {
    final request = ++_revision;
    final asked = (query.trim(), filter);
    loading = true;
    failure = null;
    // Rows of another search or filter are never shown as the answer to this one.
    if (_loaded != asked) rows = const [];
    _notify();
    try {
      final found = await repository.search(asked.$1, filter: asked.$2);
      if (request != _revision) return;
      rows = found;
      _loaded = asked;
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
    _loaded = null;
    _notify();
  }

  /// Asks the server again for [query] under another filter.
  Future<void> show(MemberFilter next, {required String query}) async {
    if (next == filter) return;
    filter = next;
    await load(query);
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
